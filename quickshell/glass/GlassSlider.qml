// Слайдер (RangeSlider из liquid-glass, MIT © 2026 Bilal Abdullah Gürşen).
// Ползунок в покое — белая «пилюля»; схваченный — большая прозрачная линза над дорожкой.
// На скорости сплющивается и тянется (squash & stretch).
//
//   GlassSlider { from: 0; to: 100; value: 40; onMoved: v => … }
import QtQuick

Item {
    id: root

    property real from: 0
    property real to: 100
    property real value: 0
    property real stepSize: 1
    /** Что лежит за контролом (например card.surface или обои): его преломляет линза. */
    property Item backdrop: null
    property bool enabled: true
    /** Держать нажатым извне (клавиатура, демо). */
    property bool down: false
    property bool dark: GlassStyle.dark
    property color accent: GlassStyle.accent
    property color track: dark ? "#34353b" : "#c6c5c9"
    property color surfaceColor: dark ? "#17181c" : "#dedfe2"
    property real trackHeight: 12        // sm 8, md 12, lg 18, xl 26
    property real restFrost: 1
    property real refraction: 37
    property real motionStretch: 3
    signal moved(real value)

    readonly property real u: trackHeight / 32
    readonly property real fraction: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0
    readonly property real lengthU: Math.max(width / u, 1)
    readonly property bool held: area.pressed || down

    implicitWidth: 240
    implicitHeight: 68 * u + 8
    opacity: enabled ? 1 : 0.4

    Spring { id: val;   target: root.fraction; omega: 30; zeta: 1 }
    Spring { id: press; target: root.held ? 1 : 0; omega: 16; zeta: 0.6 }
    // Сплющивание от скорости, сглаженное.
    property real stretch: 0
    FrameAnimation {
        running: Math.abs(root.stretch) > 1e-4 || val.moving
        onTriggered: {
            const speed = val.velocity * root.lengthU;
            const s = Math.max(-0.04, Math.min(0.04, speed * 3e-5 * root.motionStretch));
            root.stretch += (s - root.stretch) * Math.min(1, frameTime * 18);
            if (!val.moving && Math.abs(root.stretch) < 1e-4) root.stretch = 0;
        }
    }

    // ---------------- под линзой: дорожка и заливка
    readonly property real cy: height / 2
    Item {
        id: visual
        x: -80 * root.u; y: root.cy - 100 * root.u
        width: root.width + 160 * root.u; height: 300 * root.u
        Rectangle {
            id: tr
            x: 80 * root.u; y: 100 * root.u - height / 2
            width: root.width; height: root.trackHeight; radius: height / 2
            color: root.track
        }
        Rectangle {
            x: tr.x; y: tr.y; height: tr.height; radius: tr.radius
            width: Math.max(tr.height, val.value * root.width)
            visible: val.value > 0
            color: root.accent
        }
    }
    // Слой, который преломляет линза: то, что за контролом (backdrop), и сам контрол.
    // В сцене он скрыт (hideSource) — виден только сквозь стекло.
    Item {
        id: under
        x: visual.x; y: visual.y; width: visual.width; height: visual.height
        Behind { anchors.fill: parent; source: root.backdrop }
        ShaderEffectSource { anchors.fill: parent; sourceItem: visual; live: true; smooth: true }
    }
    ShaderEffectSource { sourceItem: under; hideSource: true; visible: false; width: 1; height: 1 }

    // ---------------- ползунок-линза
    readonly property real p: Math.max(-0.12, Math.min(1.15, press.value))
    readonly property real pc: Math.max(0, Math.min(1, press.value))
    readonly property real hxU: 66 + (122.5 - 66) * p
    readonly property real hyU: 34 + (60 - 34) * p
    readonly property real insetU: hxU * (1 - 0.44 * pc)
    readonly property real centerU: Math.min(lengthU - insetU, Math.max(insetU, val.value * lengthU - 22 * pc))
    readonly property real sx: 1 + Math.abs(stretch)
    readonly property real sy: 1 - Math.abs(stretch) * 0.45
    GlassSurface {
        width: root.hxU * 2 * root.u * root.sx
        height: root.hyU * 2 * root.u * root.sy
        x: (root.centerU + root.stretch * -60) * root.u - width / 2
        y: root.cy - height / 2
        backdrop: under
        lens: true
        swell: false
        restFrost: root.restFrost
        restRefraction: 6
        lensRefraction: root.refraction
        restHeight: 68 * root.u
        designHeight: 120 * root.u
        press: press.value
        tintColor: "#ffffff"
        surfaceColor: root.surfaceColor
        dark: root.dark
        lightMix: area.containsMouse ? 1 : 0
        cursor: Qt.point(area.mouseX - x, area.mouseY - y)
    }

    function setFrom(px) {
        const f = Math.max(0, Math.min(1, px / Math.max(width, 1)));
        let v = from + f * (to - from);
        if (stepSize > 0) v = Math.round(v / stepSize) * stepSize;
        v = Math.min(to, Math.max(from, v));
        if (v !== value) { value = v; moved(v); }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: mouse => root.setFrom(mouse.x)
        onPositionChanged: mouse => { if (pressed) root.setFrom(mouse.x) }
        onWheel: wheel => {
            const d = (wheel.angleDelta.y || wheel.angleDelta.x) > 0 ? 1 : -1;
            const st = root.stepSize > 0 ? root.stepSize : (root.to - root.from) / 100;
            const v = Math.min(root.to, Math.max(root.from, root.value + d * st * 5));
            if (v !== root.value) { root.value = v; root.moved(v); }
        }
    }
}
