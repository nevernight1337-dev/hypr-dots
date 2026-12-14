// «Остров» панели — кусок жидкого стекла с содержимым внутри.
import QtQuick
import "glass"

Item {
    id: root
    property Item backdrop: null
    property real padding: 8
    default property alias contents: box.data
    readonly property alias surface: glass

    implicitWidth: box.implicitWidth + padding * 2
    implicitHeight: Theme.barHeight

    GlassSurface {
        id: glass
        anchors.fill: parent
        backdrop: root.backdrop
        swell: false
        radius: height / 2          // капсула, как в iOS
        tint: Theme.glassTint
        tintColor: Theme.glassColor
        shadow: 0.6
        lightMix: hover.hovered ? 1 : 0
        cursor: hover.point.position
    }
    HoverHandler { id: hover }

    Row {
        id: box
        anchors.centerIn: parent
        spacing: 6
    }
}
