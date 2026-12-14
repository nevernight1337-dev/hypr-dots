// Меню выхода (кнопка ⏻ на панели или Super+Escape): заблокировать, выйти, сон,
// перезагрузить, выключить. Выбор — мышью или ←/→ и Enter, Esc — закрыть.
// Выбранное действие выполняется через Sweep: из нажатой кнопки расходится волна.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import "glass"

Scope {
    id: root
    // Волна живёт здесь же: ссылка на Sweep из shell.qml роняла оболочку при выходе.
    Sweep { id: sweep }
    property bool shown: false
    property int sel: 0
    property bool quiet: false   // волна закрыла экран — меню исчезает сразу, без анимации
    onShownChanged: if (shown) quiet = false

    readonly property var actions: [
        { name: Tr.tr("Заблокировать"), icon: "󰌾", tone: "#0a84ff", cmd: "loginctl lock-session", after: "lock" },
        { name: Tr.tr("Выйти"),        icon: "󰍃", tone: "#bf5af2", cmd: "if uwsm check is-active >/dev/null 2>&1; then uwsm stop; else hyprctl dispatch 'hl.dsp.exit()'; fi" },
        { name: Tr.tr("Сон"),          icon: "󰒲", tone: "#64d2ff", cmd: "systemctl suspend", after: "sleep" },
        { name: Tr.tr("Перезагрузить"), icon: "󰜉", tone: "#ff9f0a", cmd: "systemctl reboot" },
        { name: Tr.tr("Выключить"),    icon: "󰐥", tone: "#ff453a", cmd: "systemctl poweroff" }
    ]

    IpcHandler {
        target: "power"
        function toggle(): void { root.shown = !root.shown; root.sel = 0; }
        function open(): void { root.shown = true; root.sel = 0; }
        function close(): void { root.shown = false; }
        // Проба: меню, затем волна из «Выключить» — без самого действия.
        function demo(): void { root.shown = true; root.sel = 4; demoT.restart(); }
    }

    // Действие: волна из кнопки, когда она закрыла экран — команда.
    Timer { id: demoT; interval: 900; onTriggered: root.run(4, true) }
    function run(i, dry) {
        const a = actions[i];
        const tile = rep.itemAt(i);
        const c = tile ? tile.mapToItem(null, tile.width / 2, tile.width / 2) : Qt.point(win.width / 2, win.height / 2);
        sweep.play(c.x, c.y, () => {
            // Окно меню не закрываем, пока идёт волна: снятие слоя давало вспышку меню поверх неё.
            root.quiet = true;
            if (dry) return;
            Quickshell.execDetached(["sh", "-c", a.cmd]);
            // Блокировка и сон: экран блокировки встаёт поверх — тёмный экран волны убираем.
            if (a.after === "lock") closeLater.interval = 1500;
            else if (a.after === "sleep") closeLater.interval = 4000;
            else closeLater.interval = 10000;      // выход/выключение: тёмный экран до конца; если не вышло — через 10 с вернуть экран
            closeLater.restart();
        }, !!dry);
    }
    Timer { id: closeLater; onTriggered: sweep.finish() }
    Connections { target: sweep; function onRunningChanged() { if (!sweep.running) { root.shown = false; root.quiet = false; } } }

    PanelWindow {
        id: win
        visible: root.shown || appear.moving || sweep.running
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        // namespace слоя: по нему плагин находит окно для описаний стекла (GlassSurface.layerNs).
        readonly property string glassNs: GlassStyle.ns("power")
        WlrLayershell.namespace: glassNs
        WlrLayershell.keyboardFocus: root.shown && !root.quiet ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        // всё содержимое пропадает разом, когда волна закрыла экран
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        Spring { id: appear; target: root.shown ? 1 : 0; omega: root.shown ? 14 : 22; zeta: root.shown ? 0.8 : 1 }

        // Фон: то, что под меню (окна вживую), размытое и затемнённое.
        LiveCopy { id: under; screen: win.screen; active: win.visible && !GlassStyle.compositor }
        Item {
            visible: !root.quiet
            anchors.fill: parent
            opacity: Math.min(1, appear.value * 1.4)
            GlassSurface {
                anchors.fill: parent
                backdrop: under.item
                radius: 0
                tint: 0.45
                tintColor: "#050507"
                blur: 14
                shadow: 0
                swell: false
                classic: 1
                classicBlur: 26
            }
            MouseArea { anchors.fill: parent; onClicked: root.shown = false }
        }

        Text {
            visible: !root.quiet
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height / 2 - 150
            opacity: appear.value
            text: Tr.tr("До встречи")
            color: "#ffffff"
            font.family: "SF Pro Display"; font.pixelSize: 30; font.weight: Font.Bold
        }

        Row {
            visible: !root.quiet
            id: row
            anchors.centerIn: parent
            spacing: 34
            focus: root.shown
            Keys.onEscapePressed: root.shown = false
            Keys.onLeftPressed: root.sel = (root.sel + root.actions.length - 1) % root.actions.length
            Keys.onRightPressed: root.sel = (root.sel + 1) % root.actions.length
            Keys.onTabPressed: root.sel = (root.sel + 1) % root.actions.length
            Keys.onReturnPressed: root.run(root.sel)
            Keys.onEnterPressed: root.run(root.sel)
            Keys.onSpacePressed: root.run(root.sel)
            Connections { target: root; function onShownChanged() { if (root.shown) row.forceActiveFocus(); } }

            Repeater {
                id: rep
                model: root.actions
                delegate: Column {
                    id: tile
                    required property var modelData
                    required property int index
                    spacing: 12
                    width: 92
                    // появление лесенкой
                    readonly property real show: Math.max(0, Math.min(1, appear.value * 1.6 - index * 0.12))
                    opacity: show
                    transform: Translate { y: (1 - tile.show) * 30 }

                    Item {
                        width: 92; height: 92
                        // кольцо выбора с клавиатуры
                        Rectangle {
                            anchors.centerIn: parent
                            width: 104; height: 104; radius: 52
                            color: "transparent"
                            border.width: 2
                            border.color: tile.modelData.tone
                            opacity: root.sel === tile.index ? 0.9 : 0
                            Behavior on opacity { NumberAnimation { duration: 140 } }
                        }
                        GlassButton {
                            anchors.fill: parent
                            backdrop: under.item
                            text: tile.modelData.icon
                            fontFamily: Theme.fontIcon
                            fontSize: 34
                            textColor: root.sel === tile.index ? tile.modelData.tone : "#ffffff"
                            tint: 0.45
                            blur: 10
                            onClicked: root.run(tile.index)
                            onHoveredChanged: if (hovered) root.sel = tile.index
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tile.modelData.name
                        color: root.sel === tile.index ? "#ffffff" : Qt.rgba(1, 1, 1, 0.55)
                        font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium
                    }
                }
            }
        }
    }
}
