// Верхняя панель — три острова жидкого стекла: столы слева, часы по центру, статус справа.
// Стекло преломляет копию обоев (окон под панелью нет: у неё своя зона).
import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "glass"

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    // Окно выше самой панели — внизу место для тени стекла; зона окнам — только сама панель.
    implicitHeight: Theme.margin + Theme.barHeight + 36
    exclusiveZone: Theme.margin + Theme.barHeight
    color: "transparent"
    // namespace слоя: по нему плагин находит окно для описаний стекла (GlassSurface.layerNs).
    readonly property string glassNs: GlassStyle.ns("bar")
    WlrLayershell.namespace: glassNs
    // Клики ловят только острова, в остальном окно «прозрачно» для мыши.
    mask: Region {
        Region { item: left }
        Region { item: right }
        Region { item: priv }
    }

    WallpaperCopy { id: wall; screen: bar.screen }

    Item {
        x: Theme.margin * 1.25
        y: Theme.margin
        width: parent.width - Theme.margin * 2.5
        height: Theme.barHeight

        Island {
            id: left
            backdrop: wall.item
            padding: 12
            Workspaces { anchors.verticalCenter: parent.verticalCenter }
        }
        // Часы по центру — отдельное окно LiveIsland (живой остров с уведомлениями).
        // Идёт стрим / занят микрофон / камера — отдельный островок слева от статуса.
        Island {
            id: priv
            anchors.right: right.left
            anchors.rightMargin: 8
            backdrop: wall.item
            padding: 8
            visible: privacy.active
            HoverHandler { onHoveredChanged: privacy.expanded = hovered }
            Privacy { id: privacy; anchors.verticalCenter: parent.verticalCenter }
        }
        Island {
            id: right
            anchors.right: parent.right
            backdrop: wall.item
            padding: 6
            KeyboardLayout { anchors.verticalCenter: parent.verticalCenter }
            Volume { anchors.verticalCenter: parent.verticalCenter }
            Tray { bar: bar; anchors.verticalCenter: parent.verticalCenter }
            // Меню выхода
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰐥"
                color: powerHover.hovered ? "#ff453a" : Theme.text
                font.family: Theme.fontIcon; font.pixelSize: 15
                leftPadding: 4; rightPadding: 6
                Behavior on color { ColorAnimation { duration: 120 } }
                HoverHandler { id: powerHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Quickshell.execDetached(["qs", "ipc", "call", "power", "toggle"]) }
            }
        }
    }
}
