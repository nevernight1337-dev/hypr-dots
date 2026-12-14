// Карточка / панель (GlassCard из liquid-glass, MIT © 2026 Bilal Abdullah Gürşen):
// матовое стекло с изгибом к центру (radial), размытием, насыщенностью и тонкой линией по краю.
// Содержимое кладётся внутрь, как в обычный Item.
//
//   GlassCard { backdrop: page; width: 300; height: 200; Text { … } }
import QtQuick
import QtQuick.Effects

Item {
    id: root

    property Item backdrop: null
    /** Стекло рисует плагин Hyprland (см. GlassSurface.compositor). */
    property bool compositor: GlassStyle.compositor
    property bool dark: GlassStyle.dark
    property real radius: 28
    property real tint: dark ? 0.62 : 0.85
    property real blur: 3
    property color tintColor: dark ? "#282828" : "#ffffff"
    property color surfaceColor: dark ? "#1c1c1e" : "#f2f2f7"
    property real padding: 20
    /** Тень под карточкой (как CSS box-shadow оригинала). */
    property bool shadow: true
    property bool follow: false
    readonly property alias surface: glass
    default property alias content: inner.data

    // Мягкая тень, как CSS box-shadow оригинала. Тело стекла непрозрачно, источник тени под ним не виден.
    Rectangle {
        id: shape
        anchors.fill: parent
        radius: root.radius
        color: "black"
        visible: false
    }
    MultiEffect {
        visible: root.shadow
        source: shape
        anchors.fill: shape
        autoPaddingEnabled: true
        shadowEnabled: true
        shadowColor: Qt.rgba(0, 0, 0, 0.32)
        shadowBlur: 1
        blurMax: 48
        shadowVerticalOffset: 20
        opacity: 0.5
        // Стекло рисует плагин под слоем: тело тени (чёрный источник) легло бы поверх стекла.
        // Тогда тело вырезаем: остаётся только тень снаружи карточки.
        maskEnabled: glass.exact
        maskInverted: true
        maskSource: shapeMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 0.0
    }
    Item {
        id: shapeMask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle { anchors.fill: parent; radius: root.radius; color: "black"; antialiasing: true }
    }

    GlassSurface {
        id: glass
        compositor: root.compositor
        anchors.fill: parent
        backdrop: root.backdrop
        follow: root.follow
        dark: root.dark
        bendMode: "radial"
        radius: root.radius
        swell: false
        tint: root.tint
        blur: root.blur
        tintColor: root.tintColor
        surfaceColor: root.surfaceColor
        saturation: 1.5
        bendDepth: 0.7
        bendCurve: 12
        dispersion: 0
        light: 0
        shadow: 0
        borderColor: "#ffffff"
        borderAlpha: 0.45
        borderWidth: 0.95
        outlineAlpha: 0.17
        outlineWidth: 0.1
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
