// Рабочие столы Hyprland: точки и белая капля активного стола. Капля — жидкость: при переключении
// передний край летит к новому столу, задний догоняет, и по пути капля перетекает через точки,
// которые проходит (склейка «мягким минимумом» в шейдере glass/shaders/dots.frag), и отрывается.
// Клик — перейти на стол, колесо — соседний стол.
import Quickshell
import Quickshell.Hyprland
import QtQuick
import "glass"

Item {
    id: root

    // Только существующие столы (у Hyprland пустой стол исчезает, как только с него уходишь).
    readonly property var ids: Hyprland.workspaces.values.map(w => w.id).filter(i => i > 0).sort((a, b) => a - b).slice(0, 12)
    readonly property int shown: Math.max(1, ids.length)
    readonly property int activeId: Hyprland.focusedWorkspace?.id ?? 1
    readonly property int active: Math.max(0, ids.indexOf(activeId)) + 1   // номер точки, с 1
    readonly property real r: 5
    readonly property real step: 22
    readonly property real half: 9           // полудлина капли в покое (зазор до соседней точки — 8 px)
    readonly property real pad: 6            // запас по краям для сглаживания и выезда капли

    // Ширина меняется плавно, когда стол появляется или пропадает.
    Spring { id: widthS; target: 2 * root.r + (root.shown - 1) * root.step + 2 * root.pad; omega: 16; zeta: 0.85 }
    implicitWidth: widthS.value
    implicitHeight: 2 * r + 4

    function centerOf(id) { return pad + r + (id - 1) * step; }
    readonly property real goalL: centerOf(active) - half
    readonly property real goalR: centerOf(active) + half

    // Ведущий край быстрый, задний — медленнее: капля вытягивается и стягивается обратно.
    property bool toRight: true
    onActiveChanged: toRight = goalR >= right.value
    Spring { id: left;  target: root.goalL; omega: root.toRight ? 11 : 24; zeta: root.toRight ? 0.9 : 0.7 }
    Spring { id: right; target: root.goalR; omega: root.toRight ? 24 : 11; zeta: root.toRight ? 0.7 : 0.9 }
    Component.onCompleted: { left.snap(); right.snap(); }

    readonly property real len: right.value - left.value
    readonly property real thin: Math.max(0, Math.min(1, (len - 2 * half) / (2.5 * step)))

    function used(i) { const w = Hyprland.workspaces.values.find(w => w.id === root.ids[i]); return w && w.toplevels.values.length > 0 ? 1 : 0; }
    property int hoverIndex: -1

    ShaderEffect {
        width: root.width
        height: root.height
        fragmentShader: Qt.resolvedUrl("glass/shaders/dots.frag.qsb")
        property size uSize: Qt.size(width, height)
        property real uDpr: 1
        property real uCount: root.shown
        property real uStep: root.step
        property real uR: root.r
        property real uLeft: left.value
        property real uRight: right.value
        property real uThin: root.thin
        property real uK: 0.5 + 8 * root.thin
        property real uHover: root.hoverIndex
        property real uPad: root.pad
        property vector4d uUsed0: Qt.vector4d(root.used(0), root.used(1), root.used(2), root.used(3))
        property vector4d uUsed1: Qt.vector4d(root.used(4), root.used(5), root.used(6), root.used(7))
        property vector4d uUsed2: Qt.vector4d(root.used(8), root.used(9), root.used(10), root.used(11))
        property vector4d uColor: Qt.vector4d(Theme.text.r, Theme.text.g, Theme.text.b, 1)
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function indexAt(x) { return Math.max(0, Math.min(root.shown - 1, Math.round((x - 4 - root.pad - root.r) / root.step))); }
        onPositionChanged: mouse => root.hoverIndex = indexAt(mouse.x) + 1 === root.active ? -1 : indexAt(mouse.x)
        onExited: root.hoverIndex = -1
        onClicked: mouse => Hyprland.dispatch("hl.dsp.focus({ workspace = " + root.ids[indexAt(mouse.x)] + " })")
        onWheel: wheel => Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + (wheel.angleDelta.y > 0 ? "e-1" : "e+1") + "\" })")
    }
}
