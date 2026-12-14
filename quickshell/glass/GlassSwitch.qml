// Переключатель (Switch из liquid-glass, MIT © 2026 Bilal Abdullah Gürşen).
// Ручка в покое — белая матовая «пилюля». Нажата или едет — раздувается в прозрачную линзу,
// которая преломляет дорожку под собой. Можно тащить и «смахивать».
//
//   GlassSwitch { checked: true; onToggled: v => … }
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
    property color accent: GlassStyle.accent
    property color track: dark ? "#34353b" : "#c6c5c9"
    property color surfaceColor: dark ? "#17181c" : "#dedfe2"
    property real lensScale: 1.55
    property real refraction: 26
    property real knobBounce: 0.3
    signal toggled(bool value)

    // Размеры дизайна (единицы — высота дорожки 60)
    readonly property real u: height / 60
    readonly property real knobW: 81 * u
    readonly property real knobH: 51 * u
    readonly property real pad: 4.5 * u
    readonly property real travel: (137 - 81 - 9) * u

    implicitHeight: 28
    implicitWidth: height * 137 / 60
    opacity: enabled ? 1 : 0.4

    // ------------------------------------------------ движение
    property real dragPos: -1          // ≥ 0 — ручку тащат
    readonly property real goal: dragPos >= 0 ? dragPos : (checked ? 1 : 0)
    Spring {
        id: pos
        target: root.goal
        omega: root.dragPos >= 0 ? 40 : 15
        zeta: root.dragPos >= 0 ? 1 : 1 - root.knobBounce
    }
    readonly property bool travelling: dragPos < 0 && Math.abs(pos.value - goal) > 0.08
    Spring { id: press; target: area.pressed || root.down || root.travelling ? 1 : 0; omega: 16; zeta: 0.6 }

    // ------------------------------------------------ то, что под линзой: дорожка
    Item {
        id: visual
        // С запасом вокруг, чтобы линзе было что преломлять на краях холста.
        x: -root.height * 1.5; y: -root.height * 1.5
        width: root.width + root.height * 3; height: root.height * 4.5
        Rectangle {
            x: root.height * 1.5; y: root.height * 1.5
            width: root.width; height: root.height; radius: height / 2
            color: root.track
        }
        Rectangle {
            x: root.height * 1.5; y: root.height * 1.5
            width: root.width; height: root.height; radius: height / 2
            color: root.accent
            opacity: Math.max(0, Math.min(1, pos.value))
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

    // ------------------------------------------------ ручка-линза
    readonly property real p: Math.max(-0.12, Math.min(1.15, press.value))
    readonly property real hx: knobW / 2 + (knobW * lensScale / 2 - knobW / 2) * p
    readonly property real hy: knobH / 2 + (knobH * lensScale / 2 - knobH / 2) * p
    GlassSurface {
        id: knob
        x: root.pad + root.knobW / 2 + pos.value * root.travel - width / 2
        y: root.height / 2 - height / 2
        width: root.hx * 2
        height: root.hy * 2
        backdrop: under
        lens: true
        swell: false
        restFrost: 1
        restRefraction: 6
        lensRefraction: root.refraction
        restHeight: root.knobH
        designHeight: root.knobH * root.lensScale
        press: press.value
        tintColor: "#ffffff"
        surfaceColor: root.surfaceColor
        dark: root.dark
        lightMix: area.containsMouse ? 1 : 0
        cursor: Qt.point(area.mouseX - x, area.mouseY - y)
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -4
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        property real startX
        property real startPos
        property bool moved: false
        property var trail: []
        onPressed: mouse => {
            startX = mouse.x; startPos = root.checked ? 1 : 0; moved = false;
            trail = [{ x: mouse.x, t: Date.now() }];
        }
        onPositionChanged: mouse => {
            if (!pressed) return;
            const now = Date.now();
            trail.push({ x: mouse.x, t: now });
            while (trail.length > 2 && now - trail[0].t > 80) trail.shift();
            const dx = mouse.x - startX;
            if (!moved && Math.abs(dx) < 3) return;
            moved = true;
            root.dragPos = Math.max(0, Math.min(1, startPos + dx / root.travel));
        }
        onReleased: mouse => {
            const first = trail[0];
            const span = Date.now() - first.t;
            const speed = span > 0 && span <= 160 ? (mouse.x - first.x) / span : 0;
            const next = !moved ? !root.checked
                : Math.abs(speed) >= 0.11 ? speed > 0
                : root.dragPos > 0.5;
            root.dragPos = -1;
            if (next !== root.checked) { root.checked = next; root.toggled(next); }
        }
        onCanceled: root.dragPos = -1
    }
}
