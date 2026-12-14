// Стеклянная кнопка (GlassButton из liquid-glass, MIT © 2026 Bilal Abdullah Gürşen).
// Наведение — стекло «набухает» на пружинах с разной скоростью по осям (покачивается, как капля),
// нажатие — растёт, вспышка света из точки нажатия (GLOW), белый свет под пальцем (LIGHT),
// удержание с движением — стекло тянется за пальцем на резинке (PULL) и отпружинивает назад.
//
//   GlassButton { backdrop: page; text: "Готово"; onClicked: … }
//   GlassButton { backdrop: page; icon: "file:///…/icon.svg"; width: height }   // круглая
//   GlassButton { backdrop: page; text: "OK"; material: "tinted"; tintColor: "#3291FF" }
import QtQuick

Item {
    id: root

    property Item backdrop: null
    /** Стекло рисует плагин Hyprland (см. GlassSurface.compositor). */
    property bool compositor: GlassStyle.compositor
    property string text: ""
    property url icon: ""
    property real iconSize: Math.round(height * 0.42)
    property color textColor: dark || material === "tinted" ? "#ffffff" : "#1d1d1f"
    property int fontSize: Math.round(height * 0.34)
    property string fontFamily: "SF Pro Text"
    property bool enabled: true
    /** Держать нажатым извне (клавиатура, демо). */
    property bool down: area.pressed

    // Внешний вид — пробрасывается в GlassSurface
    property string material: "clear"
    property bool dark: GlassStyle.dark
    property real tint: 0.6
    property color tintColor: dark ? "#282828" : "#ffffff"
    property color surfaceColor: dark ? "#1c1c1e" : "#f2f2f7"
    property real radius: height / 2
    property real light: 1
    property real blur: 0
    /** Тянется ли за пальцем при удержании. */
    property bool pull: true
    readonly property alias surface: glass
    readonly property bool hovered: area.containsMouse
    readonly property bool pressed: area.pressed || down

    signal clicked()

    implicitHeight: 44
    implicitWidth: label.visible ? Math.max(height, label.implicitWidth + height * 0.9 + (img.visible ? iconSize + 8 : 0)) : height
    opacity: enabled ? 1 : 0.4

    // ------------------------------------------------ пружины (SPRINGS из engine.ts)
    Spring { id: press;  target: root.pressed ? 1 : 0; omega: 16; zeta: 0.6 }
    Spring { id: hovX;   target: area.containsMouse || root.pressed ? 1 : 0; omega: 17; zeta: 0.42 }
    Spring { id: hovY;   target: area.containsMouse || root.pressed ? 1 : 0; omega: 12; zeta: 0.34 }
    Spring { id: zoom;   target: root.pressed ? 1.08 : area.containsMouse ? 1.04 : 1; omega: 16; zeta: 0.6 }
    // GLOW: вспыхивает за ~1/60 с, держится не меньше 0.2 с, гаснет и расходится.
    Spring { id: glow;   omega: 60; zeta: 1 }
    Spring { id: spread; omega: 5;  zeta: 1 }
    // LIGHT: поднимается за 0.24 с с отскоком 0.2, гаснет за 0.42 с.
    Spring { id: shine;  target: root.pressed ? 1 : 0
             omega: root.pressed ? 2 * Math.PI / 0.24 : 2 * Math.PI / 0.42
             zeta: root.pressed ? 0.8 : 1 }
    // PULL: резинка за пальцем.
    readonly property real size: Math.max(width, height)
    readonly property bool small: size <= 72
    readonly property real reach: small ? 4 + 0.15 * size : Math.min(10, 3 + 0.04 * size)
    Spring { id: pullX; omega: area.pressed ? 2 * Math.PI / (0.18 + 5e-4 * root.size) : 2 * Math.PI / 0.5; zeta: area.pressed ? 1 : 0.58 }
    Spring { id: pullY; omega: pullX.omega; zeta: pullX.zeta }

    function rubber(off, limit) {
        if (!(limit > 0)) return 0;
        return Math.sign(off) * limit * (1 - 1 / (Math.abs(off) * 0.55 / limit + 1));
    }
    readonly property real stretchMax: small ? 0.2 : 0.12
    readonly property real kx: Math.min(stretchMax, 0.5 * Math.abs(pullX.value) / Math.max(width, 1) + 7e-5 * Math.abs(pullX.velocity))
    readonly property real ky: Math.min(stretchMax, 0.5 * Math.abs(pullY.value) / Math.max(height, 1) + 7e-5 * Math.abs(pullY.velocity))
    readonly property real sx: (1 + kx) / Math.sqrt(1 + ky)
    readonly property real sy: (1 + ky) / Math.sqrt(1 + kx)

    property point at: Qt.point(0, 0)
    function letGlowGo() { glow.omega = 5.5; glow.target = 0; spread.target = 1; }
    Timer { id: hold; interval: 200; onTriggered: if (!area.pressed) root.letGlowGo() }

    GlassSurface {
        id: glass
        compositor: root.compositor
        width: root.width * root.sx
        height: root.height * root.sy
        x: (root.width - width) / 2 + pullX.value
        y: (root.height - height) / 2 + pullY.value
        backdrop: root.backdrop
        material: root.material
        dark: root.dark
        tint: root.tint
        tintColor: root.tintColor
        surfaceColor: root.surfaceColor
        radius: root.radius >= root.height / 2 ? height / 2 : root.radius
        light: root.light
        blur: root.blur
        press: press.value
        hoverX: hovX.value
        hoverY: hovY.value
        glow: glow.value
        glowSpread: spread.value
        glowAt: root.at
        shine: shine.value
        shineAt: root.at
        lightMix: area.containsMouse ? 1 : 0
        cursor: Qt.point(area.mouseX, area.mouseY)
    }

    Row {
        anchors.centerIn: glass
        spacing: 8
        scale: zoom.value
        Image {
            id: img
            visible: root.icon != ""
            source: root.icon
            width: root.iconSize; height: root.iconSize
            sourceSize: Qt.size(width * 2, height * 2)
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            id: label
            visible: root.text !== ""
            text: root.text
            color: root.textColor
            font.pixelSize: root.fontSize
            font.weight: Font.DemiBold
            font.family: root.fontFamily
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        property point start
        onPressed: mouse => {
            start = Qt.point(mouse.x, mouse.y);
            root.at = Qt.point(mouse.x - width / 2, mouse.y - height / 2);
            spread.snap(0); glow.omega = 60; glow.target = 1; hold.restart();
        }
        onPositionChanged: mouse => {
            if (!pressed || !root.pull) return;
            pullX.target = root.rubber(mouse.x - start.x, root.reach);
            pullY.target = root.rubber(mouse.y - start.y, root.reach);
        }
        onReleased: mouse => {
            pullX.target = 0; pullY.target = 0;
            if (!hold.running) root.letGlowGo();
            if (containsMouse) root.clicked();
        }
        onCanceled: { pullX.target = 0; pullY.target = 0; root.letGlowGo(); }
    }
}
