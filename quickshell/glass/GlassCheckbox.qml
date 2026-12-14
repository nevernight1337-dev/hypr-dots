// Чекбокс (Checkbox из liquid-glass, MIT © 2026 Bilal Abdullah Gürşen).
// Над коробкой всегда лежит чуть большая прозрачная линза; при нажатии она набухает
// и сильнее гнёт заливку и галочку под собой.
//
//   GlassCheckbox { checked: true; text: "Уведомления"; onToggled: v => … }
import QtQuick

Item {
    id: root

    property bool checked: false
    /** Что лежит за контролом (например card.surface или обои): его преломляет линза. */
    property Item backdrop: null
    property bool enabled: true
    /** Держать нажатым извне (клавиатура, демо). */
    property bool down: false
    property bool dark: GlassStyle.dark
    property string text: ""
    property bool circle: false
    property color accent: "#3291FF"
    property color well: dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.055)
    property color surfaceColor: dark ? "#17181c" : "#dedfe2"
    property color textColor: dark ? "#f5f5f7" : "#1d1d1f"
    property real boxSize: 22
    property real swellBy: 1.18
    signal toggled(bool value)

    readonly property real u: boxSize / 100
    readonly property real cornerU: circle ? 50 : 30

    implicitHeight: boxSize
    implicitWidth: boxSize + (text !== "" ? 10 + label.implicitWidth : 0)
    opacity: enabled ? 1 : 0.4

    Spring { id: fill;  target: root.checked ? 1 : 0; omega: 18; zeta: 1 }
    Spring { id: press; target: area.pressed || root.down ? 1 : 0; omega: 16; zeta: 0.6 }

    // ---------------- под линзой: углубление, заливка, галочка
    Item {
        id: visual
        x: -root.boxSize; y: -root.boxSize
        width: root.boxSize * 3; height: root.boxSize * 4
        Rectangle {
            id: box
            x: root.boxSize; y: root.boxSize
            width: root.boxSize; height: root.boxSize
            radius: root.cornerU * root.u
            color: root.well
        }
        Rectangle {
            anchors.fill: box
            radius: box.radius
            color: root.accent
            opacity: Math.max(0, Math.min(1, fill.value))
        }
        Canvas {
            id: mark
            anchors.fill: box
            property real t: Math.max(0, Math.min(1, fill.value))
            onTChanged: requestPaint()
            onPaint: {
                const c = getContext("2d");
                c.reset();
                if (t <= 0) return;
                const s = width / 24;
                // Галочка рисуется слева направо по мере заливки.
                const pts = [[6, 12.5], [10.2, 16.5], [18, 8]];
                const l1 = Math.hypot(pts[1][0] - pts[0][0], pts[1][1] - pts[0][1]);
                const l2 = Math.hypot(pts[2][0] - pts[1][0], pts[2][1] - pts[1][1]);
                let left = t * (l1 + l2);
                c.strokeStyle = "white"; c.lineWidth = 2.6 * s; c.lineCap = "round"; c.lineJoin = "round";
                c.beginPath();
                c.moveTo(pts[0][0] * s, pts[0][1] * s);
                const a = Math.min(1, left / l1);
                c.lineTo((pts[0][0] + (pts[1][0] - pts[0][0]) * a) * s, (pts[0][1] + (pts[1][1] - pts[0][1]) * a) * s);
                left -= l1;
                if (left > 0) {
                    const b = Math.min(1, left / l2);
                    c.lineTo((pts[1][0] + (pts[2][0] - pts[1][0]) * b) * s, (pts[1][1] + (pts[2][1] - pts[1][1]) * b) * s);
                }
                c.stroke();
            }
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

    // ---------------- линза
    readonly property real p: Math.max(-0.12, Math.min(1.15, press.value))
    readonly property real restSide: boxSize * 1.2
    readonly property real side: restSide * (1 + (swellBy - 1) * p)
    GlassSurface {
        x: root.boxSize / 2 - width / 2
        y: root.boxSize / 2 - height / 2
        width: root.side; height: root.side
        backdrop: under
        lens: true
        swell: false
        restFrost: 0
        restRefraction: 37 * 0.55
        lensRefraction: 37
        restHeight: root.restSide
        designHeight: root.restSide * root.swellBy
        radius: root.circle ? height / 2 : root.cornerU * root.u * (height / 2) / (root.boxSize / 2)
        press: press.value
        surfaceColor: root.surfaceColor
        dark: root.dark
        lightMix: area.containsMouse ? 1 : 0
        cursor: Qt.point(area.mouseX - x, area.mouseY - y)
    }

    Text {
        id: label
        visible: root.text !== ""
        x: root.boxSize + 10
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: root.textColor
        font.pixelSize: 14; font.family: "SF Pro Text"
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -4
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { root.checked = !root.checked; root.toggled(root.checked); }
    }
}
