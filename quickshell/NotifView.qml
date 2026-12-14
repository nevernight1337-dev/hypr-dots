// Содержимое уведомления в живом острове: значок, заголовок, текст, кнопки действий.
import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "glass"

ColumnLayout {
    id: root
    property var notification: null
    property Item backdrop: null
    signal activated()
    signal dismissed()

    spacing: 10
    readonly property var defaultAction: (notification?.actions ?? []).find(a => a.identifier === "default") ?? null
    readonly property var buttons: (notification?.actions ?? []).filter(a => a.identifier !== "default")

    RowLayout {
        spacing: 12
        Layout.fillWidth: true

        IconImage {
            source: NotifStore.iconOf(root.notification)
            implicitSize: 40
            Layout.alignment: Qt.AlignTop
        }
        ColumnLayout {
            spacing: 2
            Layout.fillWidth: true
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: root.notification?.summary ?? ""
                    color: Theme.text
                    font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: root.notification?.appName ?? ""
                    color: Theme.textDim
                    font.family: Theme.font; font.pixelSize: 11
                }
            }
            Text {
                visible: text !== ""
                text: root.notification?.body ?? ""
                textFormat: Text.StyledText
                color: Theme.ink(0.78)
                font.family: Theme.font; font.pixelSize: 13
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }
    }

    RowLayout {
        visible: root.buttons.length > 0
        spacing: 8
        Layout.fillWidth: true
        Repeater {
            model: root.buttons
            delegate: GlassButton {
                required property var modelData
                backdrop: root.backdrop
                text: modelData.text
                height: 30
                fontSize: 12
                tint: 0.3
                pull: false
                Layout.fillWidth: true
                onClicked: { modelData.invoke(); root.activated(); }
            }
        }
    }

    // Клик по уведомлению — действие по умолчанию; смахнуть вверх — закрыть.
    TapHandler {
        onTapped: { if (root.defaultAction) root.defaultAction.invoke(); root.dismissed(); }
    }
    DragHandler {
        target: null
        xAxis.enabled: false
        onActiveChanged: if (!active && activeTranslation.y < -30) root.dismissed()
    }
}
