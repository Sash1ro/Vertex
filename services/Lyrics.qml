pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string neteaseSearchApi: "https://music.163.com/api/search/get"
    readonly property string neteaseLyricApi: "https://music.163.com/api/song/lyric"
    readonly property string lrclibApi: "https://lrclib.net/api/search"

    // Max allowed difference (seconds) between the player's duration and a NetEase result
    readonly property real durationTolerance: 3

    property bool loading: false
    property string error: ""
    property string currentLine: ""
    property string syncedLyrics: ""
    property string plainLyrics: ""
    property var lines: []
    property string source: "" // "netease" | "lrclib" | ""

    property var _req: null
    property int _token: 0
    property string _key: ""

    function cleanTitle(s: string): string {
        return s.replace(/\s*[\(\[].*?[\)\]]/g, "").replace(/\s+-\s+.*$/, "").trim();
    }

    function cleanArtist(s: string): string {
        return s.split(/\s*(?:,|&|;|\bfeat\.?|\bft\.?|\bx\b)\s*/i)[0].trim();
    }

    // songDuration is in seconds
    function fetch(songTitle, songArtist, songDuration) {
        const title = cleanTitle(songTitle ?? "");
        const artist = cleanArtist(songArtist ?? "");
        const duration = Number(songDuration) || 0;
        const key = title + "|" + artist;

        if (title === "") {
            _token++;
            if (_req)
                _req.abort();
            _key = "";
            _reset();
            loading = false;
            error = "No track";
            return;
        }

        if (key === _key && (loading || syncedLyrics !== "" || plainLyrics !== ""))
            return;

        _key = key;
        _reset();
        error = "";
        loading = true;

        const token = ++_token;
        _netease(title, artist, duration, token);
    }

    function _reset() {
        syncedLyrics = "";
        plainLyrics = "";
        lines = [];
        currentLine = "";
        source = "";
    }

    function _fail(message: string) {
        loading = false;
        error = message;
        _key = "";
    }

    function _done(src: string, synced: string, plain: string, parsed: var) {
        loading = false;
        error = "";
        source = src;
        syncedLyrics = synced;
        plainLyrics = plain;
        lines = parsed;
    }

    // Small GET helper. cb(status, json) is only called if the request is still current.
    function _get(url: string, token: int, cb: var) {
        if (_req)
            _req.abort();

        const xhr = new XMLHttpRequest();
        _req = xhr;
        xhr.open("GET", url);

        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE || token !== root._token)
                return;

            let data = null;
            if (xhr.status === 200) {
                try {
                    data = JSON.parse(xhr.responseText);
                } catch (e) {}
            }
            cb(xhr.status, data);
        };

        xhr.send();
    }

    // ───────────── NetEase (line-level LRC) ─────────────

    function _netease(title, artist, duration, token) {
        const q = encodeURIComponent((title + " " + artist).trim());

        _get(neteaseSearchApi + "?s=" + q + "&type=1&limit=10", token, (status, data) => {
            const id = root._pickNetease(data, duration);
            if (id < 0) {
                root._lrclib(title, artist, duration, token);
                return;
            }

            root._get(root.neteaseLyricApi + "?id=" + id + "&lv=1&tv=-1", token, (status2, data2) => {
                const lrc = (data2 && data2.lrc && data2.lrc.lyric) || "";
                const parsed = root.parseSynced(lrc);

                // Missing, instrumental or nearly empty lyrics → try LRCLIB
                if (parsed.length < 2) {
                    root._lrclib(title, artist, duration, token);
                    return;
                }

                const plain = parsed.map(l => l.text).join("\n");
                root._done("netease", lrc, plain, parsed);
            });
        });
    }

    function _pickNetease(data, duration): int {
        const songs = (data && data.result && data.result.songs) || [];
        if (songs.length === 0)
            return -1;

        if (duration <= 0)
            return songs[0].id;

        let best = null;
        let bestDiff = Infinity;
        for (const s of songs) {
            const diff = Math.abs((s.duration || 0) / 1000 - duration);
            if (diff < bestDiff) {
                bestDiff = diff;
                best = s;
            }
        }
        return best && bestDiff <= durationTolerance ? best.id : -1;
    }

    // ───────────── LRCLIB (fallback) ─────────────

    function _lrclib(title, artist, duration, token) {
        const queries = ["track_name=" + encodeURIComponent(title) + "&artist_name=" + encodeURIComponent(artist), "q=" + encodeURIComponent((artist + " " + title).trim()), "q=" + encodeURIComponent(title)];
        _tryLrclib(queries, 0, duration, token);
    }

    function _tryLrclib(queries, i, duration, token) {
        if (i >= queries.length) {
            _fail("Lyrics not found");
            return;
        }

        _get(lrclibApi + "?" + queries[i], token, (status, data) => {
            if (status !== 200) {
                root._fail("Lyrics API error: " + status);
                return;
            }

            const best = root.pickBest(data, duration);
            if (!best) {
                root._tryLrclib(queries, i + 1, duration, token);
                return;
            }

            const synced = best.syncedLyrics || "";
            const plain = best.plainLyrics || "";

            if (!synced && !plain) {
                root._fail("No lyrics available");
                return;
            }

            root._done("lrclib", synced, plain, root.parseSynced(synced));
        });
    }

    function pickBest(results, duration) {
        if (!Array.isArray(results) || results.length === 0)
            return null;

        let best = null;
        let bestScore = Infinity;

        for (const r of results) {
            if (!r.syncedLyrics && !r.plainLyrics)
                continue;

            let score = r.syncedLyrics ? 0 : 1000;
            if (duration > 0 && r.duration)
                score += Math.abs(r.duration - duration);

            if (score < bestScore) {
                bestScore = score;
                best = r;
            }
        }
        return best;
    }

    // ───────────── Parsing ─────────────

    // Credit lines NetEase puts at the top of its LRC (lyricist, composer, ...)
    readonly property var _creditRe: /^(作词|作曲|编曲|制作人|监制|混音|母带|和声|录音|出品|吉他|贝斯|鼓|弦乐|lyrics\s*by|composed\s*by|produced\s*by|written\s*by)\s*[:：]/i

    // Returns [{ t: seconds, text: string }]
    function parseSynced(s: string): var {
        const out = [];
        if (!s)
            return out;

        for (const raw of s.split("\n")) {
            const m = raw.match(/^((?:\[\d+:\d+(?:[.:]\d+)?\]\s*)+)(.*)$/);
            if (!m)
                continue;

            const text = m[2].trim();
            if (_creditRe.test(text))
                continue;

            const re = /\[(\d+):(\d+)(?:[.:](\d+))?\]/g;
            let t;
            while ((t = re.exec(m[1])) !== null) {
                const frac = t[3] ? parseFloat("0." + t[3]) : 0;
                out.push({
                    t: parseInt(t[1]) * 60 + parseInt(t[2]) + frac,
                    text: text
                });
            }
        }
        out.sort((a, b) => a.t - b.t);
        return out;
    }

    function indexAt(pos: real): int {
        let lo = 0, hi = lines.length - 1, res = -1;
        while (lo <= hi) {
            const mid = (lo + hi) >> 1;
            if (lines[mid].t <= pos) {
                res = mid;
                lo = mid + 1;
            } else {
                hi = mid - 1;
            }
        }
        return res;
    }
}
