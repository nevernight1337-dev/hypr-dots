// Копия обоев под окном оболочки — её преломляет жидкое стекло (GlassSurface.backdrop: copy.item).
// Сама копия не видна: в сцене она скрыта, её видно только сквозь стекло.
// offsetX/offsetY — где окно стоит на экране.
import QtQuick

Item {
    id: root
    property var screen: null
    property real offsetX: 0
    property real offsetY: 0
    readonly property alias item: wall

    Item {
        id: wall
        x: -root.offsetX
        y: -root.offsetY
        width: root.screen ? root.screen.width : 1920
        height: root.screen ? root.screen.height : 1080
        Rectangle { anchors.fill: parent; color: "#1c1c1e" }
        Image {
            anchors.fill: parent
            source: Wall.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize: Qt.size(width, height)
        }
    }
    ShaderEffectSource { sourceItem: wall; hideSource: true; visible: false; width: 1; height: 1 }
}
