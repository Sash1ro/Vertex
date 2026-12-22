pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    //scaling

    function s(v: double): double {
        return Math.ceil(v * Cache.display.scale); //qmllint disable missing-property
    }

    //strings

    function clean(str): string {
        return (str ?? "").toString().toLowerCase().trim();
    }

    //for apps name
    function normalize(str): string {
        return clean(str).replace(/\s*$.*?$\s*/g, "").replace(/\.desktop$/, "").split(".").pop().trim();
    }

    // true if both are non-empty and one contains the other
    function stringMatch(a: string, b: string): bool {
        return a !== "" && b !== "" && (a === b || a.includes(b) || b.includes(a));
    }

    function isImage(path): bool {
        if (!path || typeof path !== "string")
            return false;

        const cleanPath = path.split(/[?#]/)[0];
        return /\.(jpg|jpeg|png|gif|webp|svg|bmp|ico|tiff|heic)$/i.test(cleanPath);
    }

    function numberToKanji(input): string {
        const num = typeof input === "string" ? Number(input) : input;
        if (!Number.isInteger(num) || num < 1 || num > 100)
            return "";

        if (num === 100)
            return "百";

        const ones = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"];
        const tens = ["", "十", "二十", "三十", "四十", "五十", "六十", "七十", "八十", "九十"];

        return tens[Math.floor(num / 10)] + ones[num % 10];
    }

    //date and time

    function _pad(n: int): string {
        return n < 10 ? "0" + n : "" + n;
    }

    // Takes ms return "m:ss"
    function formatTimeMs(us: double): string {
        const total = Math.floor(us / 1e6);
        return Math.floor(total / 60) + ":" + _pad(total % 60);
    }

    // Takes seconds return "m:ss" or "hh:mm:ss"
    function formatTime(s: double): string {
        const total = Math.floor(s);
        const h = Math.floor(total / 3600);
        const m = Math.floor((total % 3600) / 60);
        const sec = total % 60;

        if (h > 0)
            return _pad(h) + ":" + _pad(m) + ":" + _pad(sec);

        return m + ":" + _pad(sec);
    }

    function secToMs(s: double): double {
        return s * 1000;
    }

    function dateToString(d: date, format: string): string {
        return d.toLocaleString(Qt.locale(), format);
    }
}
