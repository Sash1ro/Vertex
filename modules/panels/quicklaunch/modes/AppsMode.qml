import qs.enums
import qs.services
import "../../../../lib/fuzzysort.js" as Fuzzy
import ".."

LauncherMode {
    function accepts(kind, query) {
        return kind === LauncherType.Runner;
    }

    function items(q) {
        if (q === "")
            return [];
        const apps = Apps.displayedApps ?? [];
        const options = {
            keys: ["name", "id", "comment"],
            limit: 50,
            threshold: 0.3
        };

        return Fuzzy.go(q, apps, options).map(r => r.obj);
    }

    function row(item) {
        return {
            appIcon: Apps.getIcon(item) ?? "",
            thumb: "",
            glyph: "",
            title: item?.name ?? "",
            comment: item?.comment ?? ""
        };
    }

    function activate(item) {
        item.execute();
    }

    placeholder: qsTr("run...")
    icon: "sprint"
    emptyText: qsTr("Search an app, run a command or use a shortcut")
}
