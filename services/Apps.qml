pragma Singleton

import QtQuick
import Quickshell
import qs.services

Singleton {
    id: root

    readonly property list<DesktopEntry> apps: DesktopEntries.applications.values
    readonly property list<DesktopEntry> displayedApps: DesktopEntries.applications.values.filter(a => !a.noDisplay)
    readonly property string fallbackIcon: "application-x-executable"

    function getEntry(str: string): DesktopEntry {
        if (!str)
            return null;

        const lower = Utils.clean(str);
        const norm = Utils.normalize(str);

        //very long line bc of annoying formating
        return DesktopEntries.byId(str) || DesktopEntries.byId(lower) || DesktopEntries.heuristicLookup(str) || DesktopEntries.heuristicLookup(lower) || apps.find(a => Utils.clean(a.startupClass) === lower) || apps.find(a => Utils.normalize(a.name) === norm) || apps.find(a => Utils.normalize(a.id) === norm) || apps.find(a => Utils.clean(a.id).includes(lower)) || apps.find(a => Utils.clean(a.execString).includes(lower)) || null;
    }

    function getTopLevelEntry(toplevel): DesktopEntry {
        if (!toplevel)
            return null;

        const candidates = [toplevel.wayland?.appId, toplevel.appId, toplevel.wayland?.title, toplevel.title].filter(v => !!v);

        for (const val of new Set(candidates)) {
            const entry = getEntry(val);
            if (entry)
                return entry;
        }

        return null;
    }

    // true if a desktop entry matches a string (id, name or startupClass)
    function entryMatches(entry: DesktopEntry, str: string): bool {
        if (!entry || !str)
            return false;

        const cleaned = Utils.clean(str);
        const norm = Utils.normalize(str);

        return Utils.stringMatch(norm, Utils.normalize(entry.id)) || Utils.stringMatch(norm, Utils.normalize(entry.name)) || Utils.stringMatch(cleaned, Utils.clean(entry.startupClass));
    }

    function getIcon(source): string {
        const entry = typeof source === "string" ? getEntry(source) : source;
        return Quickshell.iconPath(entry?.icon, fallbackIcon);
    }

    function getIconStr(str: string): string {
        return Quickshell.iconPath(str, fallbackIcon);
    }
}
