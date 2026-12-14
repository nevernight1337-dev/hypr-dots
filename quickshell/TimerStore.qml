// Таймер обратного отсчёта. Живёт отдельно от панели: идёт, даже когда остров свёрнут
// (тогда остаток виден рядом с часами). По окончании — уведомление и звук.
pragma Singleton
import Quickshell
import QtQuick

Singleton {
    id: root

    /** Длина текущего отсчёта, с (0 — таймер не заведён). */
    property real total: 0
    property bool running: false
    property real endsAt: 0      // мс, когда закончится (пока идёт)
    property real left: 0        // с, остаток на паузе
    property real now: Date.now()

    readonly property bool active: total > 0
    readonly property real remaining: running ? Math.max(0, (endsAt - now) / 1000) : left
    readonly property real progress: total > 0 ? 1 - remaining / total : 0

    Timer {
        interval: 200
        repeat: true
        running: root.running
        onTriggered: { root.now = Date.now(); if (root.remaining <= 0) root.finish(); }
    }

    function start(sec) { total = sec; left = sec; now = Date.now(); endsAt = now + sec * 1000; running = true; }
    function pause() { left = remaining; running = false; }
    function resume() { now = Date.now(); endsAt = now + left * 1000; running = true; }
    function toggle() { if (running) pause(); else resume(); }
    function add(sec) { total += sec; if (running) endsAt += sec * 1000; else left += sec; }
    function reset() { running = false; total = 0; left = 0; }
    function finish() {
        const mins = Math.round(total / 60);
        reset();
        Quickshell.execDetached(["notify-send", "-a", Tr.tr("Таймер"), "-i", "alarm-symbolic", Tr.tr("Таймер"),
                                 Tr.tr("Прошло ") + mins + Tr.tr(" мин")]);
        Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"]);
    }

    /** 4:05, 1:02:03 */
    function fmt(s) {
        s = Math.ceil(s);
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), ss = s % 60;
        const p = n => (n < 10 ? "0" : "") + n;
        return h > 0 ? h + ":" + p(m) + ":" + p(ss) : m + ":" + p(ss);
    }
}
