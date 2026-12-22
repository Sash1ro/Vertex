pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services

Singleton {
    id: root

    readonly property list<HyprlandToplevel> toplevels: Hyprland.toplevels?.values ?? []
    readonly property bool gameModeActive: toplevels.some(t => (t.lastIpcObject?.tags ?? []).some(tag => tag.startsWith("game")))

    property var _focusHistory: ({})
    property var _pendingFocus: []
    property int _focusTries: 0

    //lookup
    function getTopLevelByStr(str: string): HyprlandToplevel {
        const cleaned = Utils.clean(str);
        if (!cleaned)
            return null;

        const norm = Utils.normalize(cleaned);

        for (const w of toplevels) {
            const appId = Utils.clean(w.wayland?.appId ?? w.lastIpcObject.class);
            if (appId && (appId === cleaned || appId === norm))
                return w;
        }

        for (const w of toplevels) {
            if (Apps.entryMatches(Apps.getTopLevelEntry(w), cleaned))
                return w;
        }

        for (const w of toplevels) {
            const title = Utils.clean(w.wayland?.title ?? w.title);
            if (Utils.stringMatch(cleaned, title))
                return w;
        }

        return null;
    }

    function _findAny(strs): HyprlandToplevel {
        for (const s of strs) {
            const w = getTopLevelByStr(s);
            if (w)
                return w;
        }
        return null;
    }

    // focus
    function focusWindow(w: HyprlandToplevel): void {
        if (!w)
            return;

        if (w.address)
            focusWindowByAddress(w.address);
        else
            w.wayland?.activate();
    }

    // accepts a single string or an array of strings
    function focusByStr(strs): void {
        const list = (Array.isArray(strs) ? strs : [strs]).filter(s => !!s);
        if (list.length === 0)
            return;

        _pendingFocus = list;
        _focusTries = 0;

        const w = _findAny(list);
        if (w) {
            focusWindow(w);
            _pendingFocus = [];
            return;
        }

        focusRetry.restart();
    }

    function focusWindowByAddress(address: string): void {
        const addr = address.startsWith("0x") ? address.slice(2) : address;
        Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${addr}" })`);
    }

    // workspaces / monitors
    function getActiveScreenName(): string {
        return Hyprland.focusedMonitor?.name ?? "";
    }

    function nextWorkspace(): void {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = "e+1" })`);
    }

    function previousWorkspace(): void {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = "e-1" })`);
    }

    function exit(): void {
        Hyprland.dispatch("hl.dsp.exit()");
    }

    function workspacesForMonitor(screen: ShellScreen): list<HyprlandWorkspace> {
        if (!screen)
            return [];
        return Hyprland.workspaces.values.filter(ws => ws.monitor?.name === screen.name);
    }

    function activeWindowForScreen(screen: ShellScreen): HyprlandToplevel {
        const ws = workspacesForMonitor(screen);
        return activeWindowForWorkspace(ws.find(w => w.active) ?? null);
    }

    function monitorForScreen(screen: ShellScreen): HyprlandMonitor {
        return screen ? (Hyprland.monitorFor(screen) ?? null) : null;
    }

    function activeWindowForWorkspace(workspace: HyprlandWorkspace): HyprlandToplevel {
        if (!workspace)
            return null;

        const alive = Array.from(toplevels);
        const history = _focusHistory[workspace.name] ?? [];

        for (const w of history) {
            if (alive.includes(w) && w.workspace === workspace)
                return w;
        }

        return alive.find(w => w.workspace === workspace) ?? null;
    }

    function fullscreenOnScreen(screen: ShellScreen): bool {
        const win = root.activeWindowForScreen(screen)?.wayland;

        if (!win || !win.fullscreen)
            return false;

        const screens = win.screens; //qmllint disable unresolved-type
        if (!screens || screens.length === 0) //qmllint disable missing-property
            return true;

        for (const s of screens) {
            if (s === screen)
                return true;
        }

        return false;
    }

    function activeWindowForMonitor(screen: ShellScreen): HyprlandToplevel {
        const monitor = monitorForScreen(screen);
        return monitor ? activeWindowForWorkspace(monitor.activeWorkspace) : null;
    }

    function _pruneHistory(): void {
        const alive = Array.from(toplevels);
        const newHistory = {};

        for (const key in _focusHistory) {
            const kept = _focusHistory[key].filter(w => alive.includes(w));
            if (kept.length > 0)
                newHistory[key] = kept;
        }

        _focusHistory = newHistory;
    }

    onToplevelsChanged: _pruneHistory()

    Timer {
        id: focusRetry

        interval: 100
        repeat: true

        onTriggered: {
            root._focusTries++;
            Hyprland.refreshToplevels();

            const w = root._findAny(root._pendingFocus);
            if (w || root._focusTries >= 15) {
                root.focusWindow(w);
                root._pendingFocus = [];
                stop();
            }
        }
    }

    Connections {
        function onActiveToplevelChanged() {
            const t = Hyprland.activeToplevel;
            if (!t || !t.workspace)
                return;

            const key = t.workspace.name;
            const prev = root._focusHistory[key] ?? [];

            const newHistory = Object.assign({}, root._focusHistory);
            newHistory[key] = [t, ...prev.filter(w => w !== t)];
            root._focusHistory = newHistory;
        }

        target: Hyprland
    }
}
