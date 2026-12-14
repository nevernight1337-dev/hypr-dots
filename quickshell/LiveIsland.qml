// Живой остров с часами по центру панели (как Dynamic Island). Пришло уведомление — остров
// сам раскрывается в панель: часы остаются сверху, под ними уведомление. Клик по часам —
// календарь и последние уведомления. Ширина и высота едут на разных пружинах, поэтому
// стекло слегка «переливается», пока растёт. Стекло — liquid-glass (MIT © 2026 Bilal Abdullah Gürşen).
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import "glass"

PanelWindow {
    id: win

    screen: Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Top
    // namespace слоя: по нему плагин находит окно для описаний стекла (GlassSurface.layerNs).
    readonly property string glassNs: GlassStyle.ns("island")
    WlrLayershell.namespace: glassNs
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    implicitWidth: 600
    // Высота — почти весь экран: панель растёт под содержимое, мышь ловит только остров (mask).
    implicitHeight: Math.max(720, (screen?.height ?? 1080) - 40)
    color: "transparent"
    mask: Region { item: hit }

    // Под стеклом — живой снимок экрана, пока остров раскрыт или едет; в покое — обои.
    LiveCopy {
        id: wall
        active: (win.goal || sw.moving || sh.moving) && !GlassStyle.compositor
        screen: win.screen
        offsetX: ((win.screen?.width ?? 1920) - win.width) / 2
        offsetY: 0
    }

    // ------------------------------------------------------------ состояние
    /** "" — закрыт, "notif" — уведомление, "center" — панель (Super+N), "media" — новый трек. */
    property string mode: ""
    property string shownMode: "notif"
    property var current: null
    onModeChanged: if (mode !== "") shownMode = mode

    /** Волна по экрану при уведомлении (Gather из shell.qml). */
    property var gatherFx: null
    readonly property real screenX: ((screen?.width ?? 1920) - width) / 2
    Binding {
        when: win.gatherFx !== null
        target: win.gatherFx
        property: "keep"
        value: Qt.rect(win.screenX + glass.x - 6, glass.y - 6, glass.width + 12, glass.height + 12)
    }
    Binding { when: win.gatherFx !== null; target: win.gatherFx; property: "keepRadius"; value: glass.radius + 6 }

    // Раскрытие: сначала снимок экрана (остров ещё свёрнут), через пару кадров — сам остров.
    property string pendingMode: ""
    Timer { id: opener; interval: 40; onTriggered: { win.mode = win.pendingMode; win.pendingMode = ""; } }
    function openAs(m) {
        if (mode === "") { wall.refresh(); pendingMode = m; opener.restart(); }
        else mode = m;
    }

    function showNext() {
        if (mode !== "" || pendingMode !== "") return;
        const n = NotifStore.take();
        if (!n) return;
        current = n;
        openAs("notif");
        pulse();
        // Волна сходится туда, где встанет раскрытый остров.
        // Волну не пускаем внутрь острова — в том виде, каким он станет раскрытым.
        // Высота — именно уведомления: shownMode переключится только через кадр (opener), и panelH
        // ещё от прошлого режима (после высокой средней панели волна уезжала на середину экрана).
        const nH = notifView.implicitHeight + 26;
        if (gatherFx && Settings.notifWave) gatherFx.play(screenX + width / 2, Theme.margin + (barH + nH) / 2,
                                    Qt.rect(screenX + cx - panelW / 2 - 6, Theme.margin - 6, panelW + 12, barH + nH + 12), 30);
    }
    function close() { mode = ""; }

    // ---- плашка «отпустите здесь» (перетаскивание на остров)
    property bool dropDone: false
    Timer {
        id: dropLeave
        interval: 250
        onTriggered: { interval = 250; if (win.mode === "drop") { win.close(); win.dropDone = false; } }
    }
    function toggleCenter() {
        if (mode === "center") { close(); return; }
        NotifStore.queue = [];
        openAs("center");
        pulse();
    }

    // Приложение само закрыло уведомление, пока оно на экране, — остров сворачивается.
    Connections {
        target: win.current
        ignoreUnknownSignals: true
        function onClosed() { win.current = null; if (win.mode === "notif") win.close(); }
    }
    // Новый трек — остров не раскрывается: в самой пилюле дата и время уступают место
    // обложке и названию, через 4 с всё сужается обратно в часы (и таймер, если он идёт).
    property bool trackFlash: false
    /** Строка песни LyrX вместо часов (пока играет LyrX с синхронным текстом, без таймера). */
    readonly property bool lyricsOn: !!(Settings.islandLyrics && LyrxStore.active && !TimerStore.active)
    /** Насколько тон острова уходит в цвет обложки (режим плеера). */
    readonly property real mediaK: (shownMode === "media" && Settings.mediaTint && MediaStore.toned) ? 0.75 * win.p : 0
    Connections {
        target: MediaStore
        function onNewTrack() { if (!Settings.trackFlash) return; win.trackFlash = true; flashTimer.restart(); win.pulse(); }
    }
    Timer { id: flashTimer; interval: 4000; onTriggered: win.trackFlash = false }
    Spring { id: flashS; target: win.trackFlash && !win.goal ? 1 : 0; omega: 14; zeta: 0.9 }
    property real mediaShown: 0
    Timer {
        interval: 100; repeat: true
        running: win.mode === "media" && open.value > 0.9 && !hover.hovered
        onTriggered: { win.mediaShown += 0.1; if (win.mediaShown >= 4.5) win.close(); }
    }

    Connections {
        target: NotifStore
        function onArrived() { if (win.mode === "") win.showNext(); else if (win.mode === "center") NotifStore.queue = []; }
    }

    // Снаружи: qs ipc call island toggle (хоткей Super+N)
    IpcHandler {
        target: "island"
        function toggle(): void { win.toggleCenter(); }
        function close(): void { win.close(); }
        // Плашка «отпустите здесь», как при перетаскивании: qs ipc call island dropHint
        function dropHint(): void { win.dropDone = false; win.openAs("drop"); win.pulse(); dropLeave.interval = 2500; dropLeave.restart(); }
        // «Сейчас играет» (как при смене трека): qs ipc call island media
        // Показать новый трек в пилюле (как при смене трека): qs ipc call island track
        function track(): void { if (MediaStore.active) { win.trackFlash = true; flashTimer.restart(); win.pulse(); } }
        function media(): void { if (MediaStore.active) { win.openAs("media"); win.mediaShown = 0; } }
        // Отладка: остров не попадает в снимки экрана (grim) — снимаем его изнутри.
        function snap(path: string): void { glass.grabToImage(r => r.saveToFile(path)); }
        function snapUnder(path: string): void { wall.item.grabToImage(r => r.saveToFile(path)); }
    }

    // Клик мимо открытого календаря закрывает его.
    HyprlandFocusGrab {
        windows: [win]
        active: win.mode === "center"
        onCleared: win.close()
    }

    // ------------------------------------------------------------ размеры и пружины
    function clamp(x, a, b) { return Math.max(a, Math.min(b, x)); }
    function lerp(a, b, t) { return a + (b - a) * t; }
    function smooth(a, b, x) { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }

    readonly property bool goal: mode !== ""
    readonly property real barH: Theme.barHeight
    readonly property real cx: width / 2
    readonly property real pillW: (trackFlash && !goal ? trackRow.implicitWidth : pillRow.implicitWidth) + 30
    readonly property real panelW: 380
    /** Предел высоты средней панели: дальше её содержимое прокручивается. */
    readonly property real centerMaxH: Math.max(300, height - Theme.margin - barH - 60)
    readonly property real panelH: (shownMode === "center" ? Math.min(centerView.implicitHeight + 6, centerMaxH) : shownMode === "media" ? mediaView.implicitHeight + 6 : shownMode === "drop" ? dropView.implicitHeight + 6 : notifView.implicitHeight) + 26

    // Ширина ведёт, высота догоняет с небольшим отскоком; закрытие — быстрее и спокойнее.
    Spring { id: sw; target: win.goal ? win.panelW : win.pillW; omega: win.goal ? 17 : 22; zeta: win.goal ? 0.78 : 0.95; Component.onCompleted: snap() }
    Spring { id: sh; target: win.goal ? win.barH + win.panelH : win.barH; omega: win.goal ? 13 : 20; zeta: win.goal ? 0.68 : 0.95; Component.onCompleted: snap() }
    // Насколько остров раскрыт (0–1): матовость, углы, проявление содержимого.
    Spring { id: open; target: win.goal ? 1 : 0; omega: win.goal ? 12 : 20; zeta: 1 }
    Spring { id: press; omega: 16; zeta: 0.6 }
    Timer { id: unpress; interval: 120; onTriggered: press.target = 0 }
    function pulse() { press.target = 1; unpress.restart(); }

    Connections {
        target: sh
        function onMovingChanged() {
            if (sh.moving || win.goal) return;
            // Закрылся: уведомление ушло, следующее — из очереди.
            if (win.current) { win.current.expire(); win.current = null; }
            win.showNext();
        }
    }

    readonly property real p: clamp(open.value, 0, 1)

    // ---- свёрнутый остров ведёт себя как стеклянная кнопка (GlassButton): наведение
    // раздувает и подсвечивает, нажатие сжимает со вспышкой, а зажатый тянется за курсором.
    readonly property bool pillHot: pillMouse.containsMouse && !win.goal
    readonly property bool pillDown: pillMouse.pressed && !win.goal
    Spring { id: hovX;  target: win.pillHot || win.pillDown ? 1 : 0; omega: 17; zeta: 0.42 }
    Spring { id: hovY;  target: win.pillHot || win.pillDown ? 1 : 0; omega: 12; zeta: 0.34 }
    Spring { id: zoom;  target: win.pillDown ? 1.07 : win.pillHot ? 1.03 : 1; omega: 16; zeta: 0.6 }
    Spring { id: glowS; omega: 60; zeta: 1 }
    Spring { id: spread; omega: 5; zeta: 1 }
    Spring { id: shine; target: win.pillDown ? 1 : 0; omega: win.pillDown ? 26 : 15; zeta: win.pillDown ? 0.8 : 1 }
    Spring { id: pullX; omega: win.pillDown ? 18 : 12.5; zeta: win.pillDown ? 1 : 0.58 }
    Spring { id: pullY; omega: pullX.omega; zeta: pullX.zeta }
    function rubber(off, limit) { return Math.sign(off) * limit * (1 - 1 / (Math.abs(off) * 0.55 / limit + 1)); }
    readonly property real kx: Math.min(0.12, 0.5 * Math.abs(pullX.value) / Math.max(sw.value, 1) + 7e-5 * Math.abs(pullX.velocity))
    readonly property real ky: Math.min(0.12, 0.5 * Math.abs(pullY.value) / Math.max(sh.value, 1) + 7e-5 * Math.abs(pullY.velocity))
    property point pressAt: Qt.point(0, 0)
    function letGlowGo() { glowS.omega = 5.5; glowS.target = 0; spread.target = 1; }
    Timer { id: glowHold; interval: 200; onTriggered: if (!pillMouse.pressed) win.letGlowGo() }

    // ------------------------------------------------------------ стекло
    GlassSurface {
        id: glass
        x: win.cx - width / 2 + pullX.value
        y: Theme.margin + (win.barH * (1 - (1 + win.ky) / Math.sqrt(1 + win.kx))) / 2 * (1 - win.p) + pullY.value
        width: Math.max(win.barH, sw.value) * (1 + win.kx) / Math.sqrt(1 + win.ky)
        height: Math.max(win.barH * 0.8, sh.value) * ((1 + win.ky) / Math.sqrt(1 + win.kx))
        designHeight: win.barH
        backdrop: wall.item
        radius: Math.min(height / 2, win.lerp(win.barH / 2, 24, win.p))
        // Раскрытый остров — прозрачнее и почти без размытия: видно, что под ним, через стекло.
        tint: win.lerp(Theme.glassTint, 0.3, win.p)
        blur: win.lerp(0, 2.5, win.p)
        light: win.lerp(1, 1.5, win.p)
        // Тон: тема, а в режиме плеера — глубокий цвет обложки.
        tintColor: {
            const base = Theme.dark
                ? Qt.rgba(win.lerp(0.11, 0.06, win.p), win.lerp(0.11, 0.06, win.p), win.lerp(0.118, 0.07, win.p), 1)
                : Qt.rgba(win.lerp(0.95, 0.97, win.p), win.lerp(0.95, 0.97, win.p), win.lerp(0.96, 0.98, win.p), 1);
            const k = win.mediaK, d = MediaStore.toneDeep;
            return Qt.rgba(win.lerp(base.r, d.r, k), win.lerp(base.g, d.g, k), win.lerp(base.b, d.b, k), 1);
        }
        saturation: win.lerp(1, 1.4, win.p)
        borderColor: "#ffffff"
        borderAlpha: 0.28 * win.p
        borderWidth: 0.6
        shadow: win.lerp(0.6, 1, win.p)
        press: press.value
        swell: !win.goal
        hoverX: hovX.value
        hoverY: hovY.value
        glow: glowS.value
        glowSpread: spread.value
        glowAt: win.pressAt
        shine: shine.value
        shineAt: win.pressAt
        lightMix: hover.hovered ? 1 : 0
        cursor: hover.point.position
        follow: sw.moving || sh.moving
    }

    // Область, которая ловит мышь, — ровно остров.
    Item {
        id: hit
        x: glass.x; y: glass.y; width: glass.width; height: glass.height
        HoverHandler { id: hover }
        // Что-то несут к острову — он раскрывается плашкой «отпустите здесь» (как уведомление),
        // брошенное ложится на полку. В открытой панели этим занимается сама полка.
        DropArea {
            id: islandDrop
            anchors.fill: parent
            enabled: win.mode !== "center"
            onEntered: {
                dropLeave.stop();
                win.dropDone = false;
                if (Settings.shelfDropOpen && win.mode !== "drop") { win.openAs("drop"); win.pulse(); }
            }
            onExited: dropLeave.restart()
            onDropped: drop => {
                dropLeave.stop();
                if (ShelfStore.addDrop(drop)) { drop.accept(Qt.CopyAction); win.dropDone = true; win.pulse(); }
                dropLeave.interval = 1100; dropLeave.restart();
            }
        }
    }

    // ------------------------------------------------------------ часы (всегда сверху)
    Item {
        id: pillArea
        x: win.cx - win.pillW / 2
        y: Theme.margin
        width: win.pillW
        height: win.barH
        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            property point start
            onPressed: mouse => {
                start = Qt.point(mouse.x, mouse.y);
                win.pressAt = Qt.point(mouse.x - width / 2, mouse.y - height / 2);
                spread.snap(0); glowS.omega = 60; glowS.target = 1; glowHold.restart();
            }
            onPositionChanged: mouse => {
                if (!pressed || win.goal) return;
                pullX.target = win.rubber(mouse.x - start.x, 9);
                pullY.target = win.rubber(mouse.y - start.y, 6);
            }
            onReleased: { pullX.target = 0; pullY.target = 0; if (!glowHold.running) win.letGlowGo(); }
            onCanceled: { pullX.target = 0; pullY.target = 0; win.letGlowGo(); }
            onClicked: win.toggleCenter()
        }
    }
    // Часы, а пока играет музыка — мини-обложка слева и эквалайзер справа.
    Row {
        id: pillRow
        x: win.cx - width / 2 + pullX.value
        y: Theme.margin + (win.barH - height) / 2 + pullY.value
        height: clock.implicitHeight
        spacing: 9
        scale: (1 + 0.04 * press.value) * zoom.value * (1 - 0.15 * flashS.value)
        opacity: 1 - flashS.value
        visible: opacity > 0.01
        Item {
            visible: MediaStore.active
            width: 20; height: 20
            anchors.verticalCenter: parent.verticalCenter
            Image {
                id: miniArt
                anchors.fill: parent
                source: MediaStore.art
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(40, 40)
                asynchronous: true
                visible: false
            }
            Rectangle { id: miniMask; anchors.fill: parent; radius: 6; visible: false; layer.enabled: true }
            MultiEffect { anchors.fill: parent; source: miniArt; maskEnabled: true; maskSource: miniMask; visible: miniArt.status === Image.Ready }
            Text { anchors.centerIn: parent; visible: miniArt.status !== Image.Ready; text: "♪"; color: MediaStore.tone; font.pixelSize: 14 }
        }
        Clock { id: clock; anchors.verticalCenter: parent.verticalCenter; visible: !win.lyricsOn }
        // Строка песни из LyrX: заливка по словам, смена строки — через растворение.
        Item {
            id: lyric
            visible: win.lyricsOn
            anchors.verticalCenter: parent.verticalCenter
            property string shown: ""
            readonly property real maxW: 380
            width: Math.max(lyBase.implicitWidth > maxW ? maxW : lyBase.implicitWidth, shown === "" ? 18 : 0)
            height: clock.implicitHeight
            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            clip: true
            Connections {
                target: LyrxStore
                function onLineChanged() { lyFade.restart(); }
            }
            Component.onCompleted: shown = LyrxStore.line ?? ""
            SequentialAnimation {
                id: lyFade
                NumberAnimation { target: lyText; property: "opacity"; to: 0; duration: 110 }
                ScriptAction { script: lyric.shown = LyrxStore.line ?? "" }
                NumberAnimation { target: lyText; property: "opacity"; to: 1; duration: 200; easing.type: Easing.OutCubic }
            }
            Item {
                id: lyText
                anchors.fill: parent
                // проигрыш — три точки
                Text {
                    visible: lyric.shown === ""
                    anchors.centerIn: parent
                    text: "• • •"
                    color: Theme.textDim
                    font.family: Theme.font; font.pixelSize: 10
                }
                Text {
                    id: lyBase
                    text: lyric.shown
                    color: Theme.textDim
                    font.family: Theme.font; font.pixelSize: Theme.fontSize; font.weight: Font.Medium
                    elide: Text.ElideRight
                    width: lyric.width
                    anchors.verticalCenter: parent.verticalCenter
                }
                Item {
                    clip: true
                    width: lyBase.width * (lyric.shown === LyrxStore.line ? LyrxStore.progress : 0)
                    height: parent.height
                    Text {
                        text: lyric.shown
                        color: Settings.mediaTint && MediaStore.toned ? Qt.lighter(MediaStore.tone, 1.15) : Theme.text
                        font: lyBase.font
                        elide: Text.ElideRight
                        width: lyBase.width
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }
        Waveform {
            visible: MediaStore.playing && Settings.pillWaveform
            anchors.verticalCenter: parent.verticalCenter
            bars: 4; barW: 2.5; maxH: 14
        }
    }
    // Новый трек: обложка + «Название — Исполнитель» на месте часов.
    Row {
        id: trackRow
        x: win.cx - width / 2 + pullX.value
        y: Theme.margin + (win.barH - height) / 2 + pullY.value
        height: 24
        spacing: 9
        opacity: flashS.value
        visible: opacity > 0.01
        scale: (0.85 + 0.15 * flashS.value) * zoom.value
        Item {
            width: 24; height: 24
            anchors.verticalCenter: parent.verticalCenter
            Image {
                id: flashArt
                anchors.fill: parent
                source: MediaStore.art
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(48, 48)
                asynchronous: true
                visible: false
            }
            Rectangle { id: flashMask; anchors.fill: parent; radius: 7; visible: false; layer.enabled: true }
            MultiEffect { anchors.fill: parent; source: flashArt; maskEnabled: true; maskSource: flashMask; visible: flashArt.status === Image.Ready }
            Text { anchors.centerIn: parent; visible: flashArt.status !== Image.Ready; text: "♪"; color: MediaStore.tone; font.pixelSize: 15 }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 300)
            elide: Text.ElideRight
            textFormat: Text.StyledText
            text: "<b>" + MediaStore.title.replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</b>"
                  + (MediaStore.artist ? "<font color='#9a9aa0'>  " + MediaStore.artist.replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</font>" : "")
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
        Waveform {
            anchors.verticalCenter: parent.verticalCenter
            bars: 4; barW: 2.5; maxH: 14
        }
    }

    // ------------------------------------------------------------ содержимое
    // Под часами, обрезано по стеклу; проявляется к концу раскрытия, при закрытии уходит первым.
    Item {
        x: glass.x
        y: Theme.margin + win.barH
        width: glass.width
        height: Math.max(0, glass.height - win.barH)
        clip: true
        HoverHandler { id: panelHover }

        Item {
            x: (parent.width - win.panelW) / 2
            width: win.panelW
            height: win.panelH
            opacity: win.goal ? win.smooth(0.55, 1, open.value) : win.smooth(0.6, 1, open.value)
            scale: win.lerp(0.94, 1, win.p)
            transformOrigin: Item.Top

            NotifView {
                id: notifView
                visible: win.shownMode === "notif"
                x: 14; y: 4
                width: parent.width - 28
                notification: win.current
                backdrop: wall.item
                onActivated: win.close()
                onDismissed: { if (win.current) win.current.dismiss(); win.current = null; win.close(); }
            }
            // Плашка «отпустите здесь»
            Item {
                id: dropView
                visible: win.shownMode === "drop"
                x: 16; y: 8
                width: parent.width - 32
                implicitHeight: 52
                Rectangle {
                    anchors.fill: parent
                    radius: 14
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, islandDrop.containsDrag ? 0.22 : 0.12)
                    border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.8)
                    border.width: 1.5
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
                Row {
                    anchors.centerIn: parent
                    spacing: 10
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: win.dropDone ? "✓" : "⤓"
                        color: win.dropDone ? "#30d158" : Theme.accent
                        font.pixelSize: 22; font.weight: Font.Bold
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: win.dropDone ? Tr.tr("На полке") + (ShelfStore.busy ? Tr.tr(" · сохраняю…") : "")
                                           : Tr.tr("Отпустите — положу на полку")
                        color: Theme.text
                        font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold
                    }
                }
            }
            MediaView {
                id: mediaView
                visible: win.shownMode === "media"
                x: 16; y: 8
                width: parent.width - 32
                backdrop: wall.item
            }
            // Много уведомлений — панель не растёт за экран, а прокручивается.
            Flickable {
                id: centerFlick
                visible: win.shownMode === "center"
                x: 14; y: 6
                width: parent.width - 28
                height: Math.max(0, win.panelH - 6)
                contentHeight: centerView.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
                // каждое открытие — сверху
                Connections { target: win; function onShownModeChanged() { centerFlick.contentY = 0; } }
                CenterView {
                    id: centerView
                    width: centerFlick.width
                    backdrop: wall.item
                    open: win.shownMode === "center" && win.goal
                }
            }
        }
    }

    // Уведомление уходит после 5 секунд ВАШЕЙ активности. Пока вы отошли (нет ввода 3 с),
    // отсчёт стоит — уведомление дождётся, пока вы снова подвинете мышь или нажмёте клавишу.
    // Пока курсор над островом — тоже ждёт. Срок, который просит приложение, не учитывается.
    IdleMonitor { id: idle; timeout: 3; respectInhibitors: false }
    property real shownFor: 0
    onCurrentChanged: shownFor = 0
    Timer {
        interval: 100
        repeat: true
        running: win.mode === "notif" && win.current !== null && open.value > 0.9 && !idle.isIdle && !hover.hovered
        onTriggered: { win.shownFor += 0.1; if (win.shownFor >= 5) win.close(); }
    }
}
