// Системный трей (Telegram, Steam, Vesktop…): клик — открыть, правый — меню.
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

RowLayout {
    required property var bar
    spacing: 2

    Repeater {
        model: SystemTray.items
        delegate: Rectangle {
            id: item
            required property SystemTrayItem modelData
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 26
            implicitHeight: 24
            radius: 8
            color: mouse.containsMouse ? Theme.glassHover : "transparent"

            IconImage {
                anchors.centerIn: parent
                implicitSize: 16
                source: item.modelData.icon
            }

            QsMenuAnchor {
                id: menu
                menu: item.modelData.menu
                anchor.item: item
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: event => {
                    if (event.button === Qt.RightButton || item.modelData.onlyMenu) {
                        if (item.modelData.hasMenu) menu.open();
                    } else if (event.button === Qt.MiddleButton) {
                        item.modelData.secondaryActivate();
                    } else {
                        item.modelData.activate();
                    }
                }
            }
        }
    }
}
