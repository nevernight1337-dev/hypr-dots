// Sweep (glass-sweep из liquid-glass, MIT): экран на миг втягивается к нажатой кнопке, и из неё
// кольцом расходится цветная волна. За фронтом — новый экран (здесь — тёмный), и когда волна
// закрыла всё, выполняется действие (выключение, блокировка…). Экран снимается один раз
// в начале — дальше он и так «уходит».
//   sweep.play(x, y, onCovered, dry)  — dry: без действия, в конце картинка возвращается
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick

Scope {
    id: fx

    // Тайминги, с (стиль "center" glass-wave-model: anticipation, travel, easing 0.22,1,0.36,1)
    readonly property real tGather: 0.6
    readonly property real tRun: 2.4
    readonly property real inhale: 33.6
    readonly property real startR: 40

    property bool running: false
    property bool dry: false
    property point at: Qt.point(0, 0)
    property var covered: null
    property bool fired: false
    property real t: 0
    property real fade: 1

    // кривая Безье как в CSS cubic-bezier(.22,1,.36,1)
    function bez(x) {
        if (x <= 0) return 0; if (x >= 1) return 1;
        const b = (s, a, c) => { const r = 1 - s; return 3 * r * r * s * a + 3 * r * s * s * c + s * s * s; };
        let lo = 0, hi = 1;
        for (let i = 0; i < 24; i++) { const s = (lo + hi) / 2; if (b(s, 0.22, 0.36) < x) lo = s; else hi = s; }
        return b((lo + hi) / 2, 1, 1);
    }
    function sm(a, b, x) { const k = Math.max(0, Math.min(1, (x - a) / (b - a))); return k * k * (3 - 2 * k); }

    readonly property real reach: {
        const w = win.width, h = win.height, x = at.x, y = at.y;
        return Math.max(Math.hypot(x, y), Math.hypot(w - x, y), Math.hypot(x, h - y), Math.hypot(w - x, h - y));
    }
    readonly property real k: Math.max(0, (t - tGather) / tRun)
    readonly property real moved: bez(k)
    readonly property real radius: startR + moved * (reach + 260)
    readonly property real gravity: inhale * (t < tGather ? sm(0, tGather, t) : 1 - sm(0, 0.3, k))
    readonly property real energy: sm(0, 0.06, k) * (1 - sm(0.5, 1, k))
    readonly property real glow: sm(0, 0.04, k) * (1 - sm(0.55, 0.95, k))
    readonly property real dim: t < tGather ? sm(0, tGather, t) : 1 - sm(0, 0.4, k)

    function play(x, y, onCovered, isDry) {
        if (running) return;
        at = Qt.point(x, y);
        covered = onCovered || null;
        dry = !!isDry;
        fired = false; t = 0; fade = 1;
        copy.captureFrame();
        starter.restart();
    }
    Timer { id: starter; interval: 45; onTriggered: fx.running = true }

    FrameAnimation {
        running: fx.running && copy.hasContent
        onTriggered: {
            fx.t += Math.min(frameTime, 0.05);
            if (!fx.fired && fx.radius > fx.reach + 90) {
                fx.fired = true;
                if (fx.covered) fx.covered();
            }
            if (fx.k >= 1) {
                if (fx.dry) fx.fade = Math.max(0, fx.fade - Math.min(frameTime, 0.05) / 0.45);
                if (!fx.dry || fx.fade <= 0) { if (fx.dry) fx.running = false; }
            }
        }
    }
    /** Убрать тёмный экран (после блокировки/сна — когда под ним уже то, что нужно). */
    function finish() { running = false; }

    IpcHandler {
        target: "sweep"
        function test(): void { fx.play(win.width / 2, win.height / 2, null, true); }
    }

    PanelWindow {
        id: win
        visible: fx.running
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-sweep"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        // Без маски окно ловит весь ввод: пока идёт волна, клики никуда не попадают.

        ScreencopyView {
            id: copy
            anchors.fill: parent
            captureSource: win.screen
            live: false
            paintCursor: false
        }
        ShaderEffectSource {
            id: pageSrc
            sourceItem: copy
            hideSource: true
            live: true
            mipmap: true
            smooth: true
            visible: false
        }
        ShaderEffect {
            anchors.fill: parent
            visible: copy.hasContent
            opacity: fx.fade
            fragmentShader: Qt.resolvedUrl("glass/shaders/sweep.frag.qsb")
            property var uPage: pageSrc
            property size uRes: Qt.size(width, height)
            property point uO: fx.at
            property real uRadius: fx.radius
            property real uEnergy: fx.energy
            property real uGravity: fx.gravity
            property real uGlow: fx.glow
            property real uTime: fx.t
            property real uDim: fx.dim
            property vector4d uNew: Qt.vector4d(0.02, 0.02, 0.03, 1)
            // палитра colorful (glass-wave-model)
            property vector4d uPal0: Qt.vector4d(255/255, 201/255, 21/255, 1)
            property vector4d uPal1: Qt.vector4d(126/255, 196/255, 255/255, 1)
            property vector4d uPal2: Qt.vector4d(180/255, 40/255, 230/255, 1)
            property vector4d uPal3: Qt.vector4d(235/255, 100/255, 160/255, 1)
            property vector4d uPal4: Qt.vector4d(255/255, 176/255, 122/255, 1)
            property vector4d uPal5: Qt.vector4d(154/255, 160/255, 255/255, 1)
            property vector4d uPal6: Qt.vector4d(127/255, 217/255, 238/255, 1)
            property vector4d uAhead: Qt.vector4d(255/255, 122/255, 182/255, 1)
            property vector4d uBehind: Qt.vector4d(90/255, 190/255, 255/255, 1)
        }
    }
}
