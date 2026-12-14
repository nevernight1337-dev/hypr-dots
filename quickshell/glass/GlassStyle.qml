// Общий стиль всего стекла: оболочка задаёт его из настроек, каждое GlassSurface подхватывает.
// classic: 0 — жидкое стекло (преломление, блики по краю), 1 — классическое размытие,
// как в iOS до 26-й версии (матовое стекло без линзы). Переход между ними плавный.
pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: style
    /** Цель: 0 или 1. */
    property real classicTarget: 0
    /** Сила размытия в классическом режиме, px. */
    property real classicBlur: 22
    property real classic: classicTarget
    /** Тёмная тема (задаёт shell.qml из Settings.theme). */
    property bool dark: true
    /** Акцент (переключатели, ползунки) — из настроек оформления. */
    property color accent: "#3291FF"
    /** Стекло рисует плагин Hyprland (~/src/hypr-liquid-glass) под слоями quickshell-glass*.
        Новый плагин (exact) рисует тот же шейдер glass.frag по описаниям от GlassSurface — вид как у
        стекла оболочки; старый — стекло по альфе слоя, оболочка кладёт сверху тонировку и блики.
        Решается один раз при запуске (qs-run проверяет плагин и ставит QS_LAYER_GLASS=1):
        namespace слоя после создания окна не меняется. */
    readonly property bool compositor: Quickshell.env("QS_LAYER_GLASS") === "1"
    /** Плагин рисует стекло по описаниям от оболочки (тем же шейдером): ответил на liquidglass ping. */
    readonly property bool exact: compositor && pluginExact
    /** namespace для окна со стеклом: name — прежнее имя без "quickshell-". */
    function ns(name) { return compositor ? "quickshell-glass-" + name : "quickshell-" + name; }
    Behavior on classic { NumberAnimation { duration: 450; easing.type: Easing.InOutCubic } }

    // ---------------------------------------------------------------- связь с плагином
    // Плагин Hyprland (~/src/hypr-liquid-glass): описания стёкол уходят командой
    // `liquidglass` в сокет Hyprland, по строке на стекло:
    //   set <id> <ns> <монитор> <x> <y> <w> <h> <dpr> <прозрачность> <глубина> <униформа>=<числа> …
    //   del <id>
    // Плагин «liquidglass 2» держит ещё постоянный сокет .liquidglass.sock: туда строки уходят
    // сразу, без ответа, и плагин применяет описание вместе с ближайшим кадром слоя — стекло
    // и содержимое меняются в одном кадре. Без него (плагин «1») изменения за кадр уходят одним
    // запросом, пока запрос в пути, следующий ждёт: стекло может обновляться реже кадров.

    /** Плагин ответил на ping: умеет рисовать стекло по описаниям. */
    property bool pluginExact: false
    /** Плагин держит постоянный сокет описаний. */
    property bool pluginStream: false
    /** Последнее отправленное описание каждого стекла: после переподключения уходят заново. */
    property var known: ({})
    property var dirty: ({})
    /** Записать накопленное в постоянный сокет. Плагин применит это с ближайшим кадром слоя. */
    function flushStream() {
        if (!stream.connected) return;
        let out = "";
        for (const id in dirty) out += line(id, dirty[id]) + "\n";
        if (out === "") return;
        dirty = {};
        stream.write(out);
        stream.flush();
    }
    property int nextId: 1
    property var pending: ({})
    property bool busy: false
    property string inflight: ""
    onPluginExactChanged: if (pluginExact) Qt.callLater(style.send)

    function newId() { return nextId++; }
    function line(id, desc) { return desc ? "set " + id + " " + desc : "del " + id; }
    function put(id, desc) {
        if (desc) known[id] = desc; else delete known[id];
        if (stream.connected) {
            // За кадр стекло меняется по многу раз (каждое свойство пересчитывает описание):
            // копим и пишем один раз — в afterAnimating окна (до отрисовки кадра, см. GlassSurface),
            // а если кадра не будет — в конце обработки событий.
            dirty[id] = desc;
            Qt.callLater(style.flushStream);
            return;
        }
        pending[id] = desc;
        Qt.callLater(style.send);
    }
    /** Униформы glass.frag (члены uniform-блока, кроме qt_*): их значения берутся у ShaderEffect.
        Поменялся блок в glass.frag — поправить и здесь (и пересобрать плагин: make glass-frag). */
    readonly property var names: [
        "uSize", "uCenter", "uHalf", "uLightDir", "uUnit", "uDevicePx", "uRadius", "uBevel",
        "uBodyX", "uBand", "uFieldRadius", "uCorners", "uFieldCorners", "uDrop", "uDrop0", "uDrop1",
        "uDrop2", "uDrop3", "uDropCount", "uBlob", "uBlobShape", "uBlobNeck", "uBlobFade", "uRim",
        "uCaustic", "uInner", "uTopRefl", "uTopBase", "uRimWidth", "uFresnel", "uShadow", "uShadowSoft",
        "uShadowOffset", "uShadowFlush", "uLightMix", "uEdgeClear", "uSurface", "uColor", "uBorder", "uBorderWidth",
        "uBorderAlpha", "uOutline", "uOutlineWidth", "uTextured", "uRefract", "uMag", "uDisp", "uBlurCenter",
        "uBlurEdge", "uBlurShift", "uFrost", "uFrostBlur", "uFrostMix", "uFrostEdge", "uSaturation", "uBendCurve",
        "uEdgeBand", "uRadial", "uBezel", "uBezelShine", "uGlow", "uGlowHalo", "uGlowBlob", "uLight",
        "uBlobMat", "uBlobLine", "uBlobLook", "uBackSkip", "uCssPx", "uAroundBox", "uAroundScale", "uReach",
        "uMirror", "uSeen", "uBounce", "uFall", "uSoft", "uUnder"
    ]
    function request(text) {
        inflight = text;
        busy = true;
        sock.connected = true;
    }
    function send() {
        if (busy || !pluginExact || stream.connected) return;
        const ids = Object.keys(pending);
        if (ids.length === 0) return;
        let req = "liquidglass";
        for (const id of ids) req += "\n" + line(id, pending[id]);
        pending = {};
        request(req);
    }

    Socket {
        id: sock
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hypr/" + Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") + "/.socket.sock"
        parser: SplitParser {
            onRead: text => {
                const t = text.trim();
                if (t === "liquidglass 1" || t === "liquidglass 2") style.pluginExact = true;
                if (t === "liquidglass 2") style.pluginStream = true;
            }
        }
        onConnectedChanged: {
            if (connected) {
                write(style.inflight);
                flush();
            } else {
                style.busy = false;
                Qt.callLater(style.send);
            }
        }
    }

    // Постоянное соединение (плагин «2»). Ответов нет. Порвалось — снова запросами через sock.
    Socket {
        id: stream
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hypr/" + Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") + "/.liquidglass.sock"
        connected: style.pluginStream
        onConnectedChanged: {
            if (connected) {
                let all = "reset\n";
                for (const id in style.known) all += style.line(id, style.known[id]) + "\n";
                style.pending = {};
                style.dirty = {};
                write(all);
                flush();
            } else {
                for (const id in style.known) style.pending[id] = style.known[id];
                Qt.callLater(style.send);
            }
        }
    }

    // При запуске (и перезагрузке оболочки) — забыть старые стёкла и спросить, умеет ли плагин.
    Component.onCompleted: if (compositor) request("liquidglass ping\nreset")
}
// Новый плагин подхватывается только после перезахода в Hyprland (тогда же перезапускается оболочка).
