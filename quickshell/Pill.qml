// Кнопка панели: значок + подпись, подсветка при наведении.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: pill
    property string icon: ""
    property string label: ""
    signal clicked()
    signal wheel(int delta)

    Layout.alignment: Qt.AlignVCenter
    implicitHeight: 24
    implicitWidth: row.implicitWidth + 16
    radius: 8
    color: mouse.containsMouse ? Theme.glassHover : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5
        Text {
            visible: pill.icon !== ""
            text: pill.icon
            color: Theme.text
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontSize + 2
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            visible: pill.label !== ""
            text: pill.label
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pill.clicked()
        onWheel: event => pill.wheel(event.angleDelta.y)
    }
}
