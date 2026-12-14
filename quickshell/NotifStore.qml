// Сервер уведомлений (org.freedesktop.Notifications) и их очередь для живого острова.
pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: store

    /** Ждут показа в острове (первая — следующая). */
    property var queue: []
    /** Последние уведомления (новые сверху) — для открытого острова. */
    property var history: []
    readonly property int historyMax: 20
    readonly property int defaultTimeout: 6000

    signal arrived()

    function take() {
        if (queue.length === 0) return null;
        const n = queue[0];
        queue = queue.slice(1);
        return n;
    }
    // Закрыто: из очереди уходит всегда, из истории — только если его смахнули/закрыли руками.
    function closedOne(n, reason) {
        queue = queue.filter(x => x !== n);
        if (reason === NotificationCloseReason.Dismissed) history = history.filter(x => x.n !== n);
        else history = history.map(x => x.n === n ? Object.assign({}, x, { n: null }) : x);
    }
    function removeEntry(h) {
        history = history.filter(x => x !== h);
        if (h.n) h.n.dismiss();
    }
    IpcHandler {
        target: "notifs"
        function clear(): void { store.clearHistory(); }
    }
    function clearHistory() {
        for (const h of history) if (h.n) h.n.dismiss();
        history = [];
    }

    /** Значок уведомления: картинка, значок из темы или из .desktop, иначе общий. */
    function iconOf(n) {
        if (!n) return "";
        if (n.image) return n.image;
        const ic = n.appIcon;
        if (ic && (ic.startsWith("/") || ic.includes("://"))) return ic.startsWith("/") ? "file://" + ic : ic;
        const found = ic ? Quickshell.iconPath(ic, true) : "";
        if (found) return found;
        const e = n.desktopEntry ? DesktopEntries.byId(n.desktopEntry) : null;
        if (e?.icon && Quickshell.iconPath(e.icon, true)) return Quickshell.iconPath(e.icon, true);
        return Quickshell.iconPath("preferences-system-notifications", true);
    }

    NotificationServer {
        keepOnReload: false
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true;
            n.closed.connect(reason => store.closedOne(n, reason));
            store.queue = store.queue.filter(x => x !== n).concat([n]);
            const h = { n: n, summary: n.summary, body: n.body, app: n.appName, icon: store.iconOf(n), time: new Date() };
            store.history = [h].concat(store.history.filter(x => x.n !== n)).slice(0, store.historyMax);
            store.arrived();
        }
    }
}
