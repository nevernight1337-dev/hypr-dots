// Всплывашка внизу по центру: смена раскладки и громкости. Жидкое стекло «вздрагивает»
// при каждом изменении (короткое нажатие пружиной) и уходит само через 1.4 с.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import QtQuick
import "glass"

Scope {
    id: osd

    property string kind: "layout"          // layout | volume
    property string layoutCode: "EN"
    property string layoutName: "English"
    property bool shown: false
    // Первые секунды после запуска события приходят сами (начальное состояние) — их не показываем.
    property bool ready: false
    Timer { running: true; interval: 2500; onTriggered: osd.ready = true }
    Timer { id: hideTimer; interval: 1400; onTriggered: osd.shown = false }

    signal pulse()
    // Для вкладки «Тесты»: qs ipc call osd layout / volume
    IpcHandler {
        target: "osd"
        function layout(): void { osd.show("layout"); }
        function volume(): void { osd.show("volume"); }
    }
    function show(k) {
        if (!ready) return;
        // Снимок экрана — пока всплывашки ещё нет на экране.
        if (!shown && appear.value < 0.01) wall.refresh();
        kind = k;
        shown = true;
        hideTimer.restart();
        pulse();
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "activelayout") return;
            const name = event.data.split(",").pop();
            const low = name.toLowerCase();
            osd.layoutCode = low.startsWith("russian") ? "RU" : low.startsWith("english") ? "EN" : name.slice(0, 2).toUpperCase();
            osd.layoutName = low.startsWith("russian") ? Tr.tr("Русская") : low.startsWith("english") ? "English" : name;
            osd.show("layout");
        }
    }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    onVolumeChanged: show("volume")
    onMutedChanged: show("volume")

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        readonly property string glassNs: GlassStyle.ns("osd")
        WlrLayershell.namespace: glassNs
        exclusionMode: ExclusionMode.Ignore
        anchors.bottom: true
        margins.bottom: 90
        implicitWidth: 360
        implicitHeight: 140
        color: "transparent"
        mask: Region { x: -4; y: -4; width: 1; height: 1 }   // мышь насквозь (пустой Region = «маски нет»)
        visible: osd.shown || appear.value > 0.002

        // Где окно на экране (по центру внизу) — для копии обоев.
        // Под стеклом — живой снимок экрана, пока всплывашка видна.
        LiveCopy {
            id: wall
            active: (osd.shown || appear.moving) && !GlassStyle.compositor
            screen: win.screen
            offsetX: ((win.screen?.width ?? 1920) - win.width) / 2
            offsetY: (win.screen?.height ?? 1080) - 90 - win.height
        }

        Spring { id: appear; target: osd.shown ? 1 : 0; omega: 15; zeta: 0.72 }
        Spring { id: press; omega: 16; zeta: 0.6 }
        Timer { id: release; interval: 110; onTriggered: press.target = 0 }
        Connections { target: osd; function onPulse() { press.target = 1; release.restart(); } }

        readonly property real bodyW: osd.kind === "volume" ? 280 : 200
        Spring { id: bw; target: win.bodyW; omega: 14; zeta: 0.75; Component.onCompleted: snap() }

        GlassSurface {
            id: glass
            readonly property real k: 0.6 + 0.4 * appear.value
            width: bw.value * k
            height: 60 * k
            x: (win.width - width) / 2
            y: 30 + (60 - height) / 2 + (1 - appear.value) * 24
            opacity: Math.max(0, Math.min(1, appear.value))
            backdrop: wall.item
            tint: Theme.glassTint + 0.1
            tintColor: Theme.glassColor
            press: press.value
            hoverX: press.value * 0.6
            hoverY: press.value * 0.6
            glow: press.value * 0.5
            glowSpread: 1 - press.value
            follow: appear.moving

            // ---- раскладка
            Row {
                visible: osd.kind === "layout"
                anchors.centerIn: parent
                spacing: 12
                scale: glass.k
                Text {
                    text: osd.layoutCode
                    color: Theme.text
                    font.family: Theme.font; font.pixelSize: 24; font.weight: Font.Bold
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: osd.layoutName
                    color: Theme.textDim
                    font.family: Theme.font; font.pixelSize: 15
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // ---- громкость
            Row {
                visible: osd.kind === "volume"
                anchors.centerIn: parent
                spacing: 12
                scale: glass.k
                Text {
                    text: osd.muted ? "󰝟" : osd.volume < 0.34 ? "󰕿" : osd.volume < 0.67 ? "󰖀" : "󰕾"
                    color: Theme.text
                    font.family: Theme.fontIcon; font.pixelSize: 22
                    anchors.verticalCenter: parent.verticalCenter
                }
                Item {
                    width: 160; height: 8
                    anchors.verticalCenter: parent.verticalCenter
                    Rectangle { anchors.fill: parent; radius: 4; color: Theme.ink(0.16) }
                    Spring { id: vol; target: osd.muted ? 0 : osd.volume; omega: 20; zeta: 1 }
                    Rectangle {
                        height: parent.height; radius: 4
                        width: Math.max(height, parent.width * Math.min(1, vol.value))
                        visible: vol.value > 0.005
                        color: Theme.text
                    }
                }
                Text {
                    text: osd.muted ? Tr.tr("выкл") : Math.round(osd.volume * 100)
                    color: Theme.textDim
                    font.family: Theme.font; font.pixelSize: 14; font.weight: Font.Medium
                    width: 34
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }
}
