// Волна по экрану, когда приходит уведомление (glass-gather из liquid-glass, MIT):
// всё вокруг острова на треть секунды стягивается к нему, отпускает, и по экрану бежит гребень.
// Экран снимается один раз в начале: живой захват Quickshell видит и само окно волны.
// Картинка видна только там, где волна её сдвигает, — остальной экран живой.
// Окно эффекта не попадает в свой же захват (правило слоя quickshell-fx* в hyprland.lua).
// Во время полноэкранной игры волны нет.
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

Scope {
    id: fx

    // Константы GATHER (glass-gather.ts)
    readonly property real span: 420
    readonly property real reach: span * 1.15
    readonly property real tIn: 360
    readonly property real tRelease: 220
    readonly property real tRun: 1100
    readonly property real tRamp: 140
    readonly property real tRingIn: 120
    readonly property real peek: 0.08
    readonly property real tight: 28

    property bool running: false
    property point at: Qt.point(0, 0)
    /** Что оставить живым посреди волны (остров): x, y, ширина, высота, радиус. */
    property rect keep: Qt.rect(0, 0, 0, 0)
    property real keepRadius: 0

    property real t: 0
    property real gatherK: 0
    property real front: 0
    property real ring: 0
    property real top0: 1

    // Волну по возможности рисует плагин Hyprland (~/src/hypr-liquid-glass): он гнёт живой
    // кадр, экран не снимается и окна под волной не замирают. Если в загруженном плагине волны
    // нет (старая сборка до перезахода в Hyprland) — ниже прежняя волна оболочки по снимку.
    property bool pluginWave: true
    property point pendingAt: Qt.point(0, 0)
    // Новая сборка плагина рисует волну ДО слоёв оболочки — остров и панели ложатся поверх
    // уже изогнутого кадра, «не трогать» им не нужно. Наоборот: прямоугольник keep оставался
    // неизогнутым и выглядел как наложенный снимок экрана (особенно когда остров уже свернулся).
    // Старая сборка (Hyprland ещё держит в памяти удалённый файл плагина — до перезахода)
    // гнёт весь кадр, ей keep ещё нужен.
    property bool waveUnderShell: false
    Process {
        running: true
        command: ["sh", "-c", "grep -q 'liquid-glass.so (deleted)' /proc/$(pgrep -x Hyprland | head -1)/maps && echo old || echo new"]
        stdout: StdioCollector { onStreamFinished: fx.waveUnderShell = text.trim() === "new" }
    }
    Process {
        id: waveProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.indexOf("error") < 0) return;
                fx.pluginWave = false;          // не умеет — больше не спрашиваем
                fx.playLocal(fx.pendingAt.x, fx.pendingAt.y);
            }
        }
    }

    /** keepRect/keepR — что не трогать (остров в раскрытом виде); без них — текущий keep. */
    function play(x, y, keepRect, keepR) {
        if (!Theme.fxFull || Hyprland.focusedWorkspace?.hasFullscreen) return;
        const k0 = keepRect ?? keep, r = keepR ?? keepRadius;
        if (pluginWave) {
            const k = waveUnderShell ? Qt.rect(0, 0, 0, 0) : k0;
            pendingAt = Qt.point(x, y);
            const n = v => Math.round(v);
            waveProc.command = ["hyprctl", "eval",
                "hl.plugin.liquid_glass.wave({ x = " + n(x) + ", y = " + n(y)
                + (k.width > 0 ? ", keep = { x = " + n(k.x) + ", y = " + n(k.y) + ", w = " + n(k.width) + ", h = " + n(k.height) + " }, keep_radius = " + n(r) : "")
                + " })"];
            waveProc.running = true;
            return;
        }
        playLocal(x, y);
    }
    function playLocal(x, y) {
        at = Qt.point(x, y);
        t = 0; top0 = 1; gatherK = 0; front = 0; ring = 0;
        // Снимок экрана — до того, как окно волны появится (иначе волна гнула бы сама себя).
        copy.captureFrame();
        starter.restart();
    }
    Timer { id: starter; interval: 40; onTriggered: fx.running = true }

    function ease(x) { return x * x * (3 - 2 * x); }
    function clamp(x) { return Math.max(0, Math.min(1, x)); }
    function step(ms) {
        t += ms;
        if (t < tIn) {
            const pull = t / tIn;
            top0 = ease(pull) * pull;
            gatherK = top0; front = 0; ring = 0;
            return true;
        }
        const since = t - tIn;
        const k = clamp(since / tRun);
        if (k >= 1) return false;
        gatherK = top0 * Math.pow(Math.max(0, 1 - since / tRelease), 2);
        front = (peek + (1 - peek) * (1 - Math.pow(1 - k, 2.4))) * reach;
        ring = Math.pow(1 - k, 1.2) * ease(clamp(since / tRamp)) * ease(clamp(since / tRingIn));
        return true;
    }

    IpcHandler {
        target: "gather"
        function play(): void { fx.play(960, 120); }
        // Отладка: окно волны не попадает в снимки экрана (grim) — снимаем его изнутри.
        function snap(path: string): void { eff.grabToImage(r => r.saveToFile(path)); }
    }

    PanelWindow {
        id: win
        visible: fx.running
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-fx-gather"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        // Мышь проходит насквозь. Пустой Region Qt понимает как «маски нет» (всё окно ловит мышь),
        // поэтому маска — пиксель за краем окна: он обрезается, и область ввода пуста.
        mask: Region { x: -4; y: -4; width: 1; height: 1 }
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        ScreencopyView {
            id: copy
            anchors.fill: parent
            captureSource: win.screen
            live: false
            paintCursor: false
        }
        ShaderEffectSource {
            id: page
            sourceItem: copy
            hideSource: true
            live: true
            mipmap: true
            smooth: true
            visible: false
        }

        ShaderEffect {
            id: eff
            anchors.fill: parent
            visible: copy.hasContent
            fragmentShader: Qt.resolvedUrl("glass/shaders/gather.frag.qsb")
            property var uPage: page
            property point uRes: Qt.point(width, height)
            property real uDpr: 1
            property point uO: fx.at
            property real uSpan: fx.span
            property real uReach: fx.reach
            property real uScale: Math.max(0.25, Math.min(1, fx.span / 600))
            property real uGather: fx.gatherK
            property real uHaze: fx.gatherK
            property real uFront: fx.front
            property real uWidth: 0.5 * fx.reach / Math.sqrt(fx.tight)
            property real uRing: fx.ring
            property point uLean: Qt.point(0.16, 0.45)
            property vector4d uWave: Qt.vector4d(16, 22, 8, 14)
            property real uSplit: 2
            property vector4d uKeep: fx.keep.width > 0
                ? Qt.vector4d(fx.keep.x + fx.keep.width / 2, fx.keep.y + fx.keep.height / 2, fx.keep.width / 2, fx.keep.height / 2)
                : Qt.vector4d(0, 0, 0, 0)
            property real uKeepR: Math.min(fx.keepRadius, fx.keep.width / 2, fx.keep.height / 2)
        }

        // Отсчёт идёт, когда первый кадр экрана уже снят (окно только что появилось).
        FrameAnimation {
            running: fx.running && copy.hasContent
            onTriggered: if (!fx.step(Math.min(frameTime, 1 / 30) * 1000)) fx.running = false
        }
    }
}
