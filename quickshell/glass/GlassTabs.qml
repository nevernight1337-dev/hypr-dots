// Вкладки / сегменты (GlassTabs + GlassLens из liquid-glass, MIT © 2026 Bilal Abdullah Gürşen).
// Выбранный сегмент — матовая подсветка. При смене она отрывается, раздувается в прозрачную
// линзу (+12 % ширины, +35 % высоты), едет к новому месту, преломляя подписи, и оседает.
//
//   GlassTabs { model: ["День", "Неделя", "Месяц"]; currentIndex: 0; onActivated: i => … }
import QtQuick

Item {
    id: root

    property var model: []
    /** Что лежит за контролом (например card.surface или обои): его преломляет линза. */
    property Item backdrop: null
    property int currentIndex: 0
    property bool dark: GlassStyle.dark
    property real itemHeight: 32           // sm 28, md 32, lg 40
    property real itemPadding: 14
    property int fontSize: 13
    property color highlight: dark ? "#404040" : "#ffffff"
    property color well: dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05)
    property color surfaceColor: dark ? "#17181c" : "#dedfe2"
    property color textColor: dark ? "#ffffff" : "#171717"
    property color mutedColor: dark ? "#a3a3a3" : "#737373"
    signal activated(int index)

    implicitWidth: row.width + 8
    implicitHeight: itemHeight + 8

    // ---------------- под линзой: подложка и подписи
    Item {
        id: visual
        x: -16; y: -root.itemHeight
        width: root.width + 32; height: root.height + root.itemHeight * 2.6
        Rectangle {
            x: 16; y: root.itemHeight
            width: root.width; height: root.height; radius: height / 2
            color: root.well
        }
        Row {
            id: row
            x: 16 + 4; y: root.itemHeight + 4
            spacing: 4
            Repeater {
                id: tabsRep
                model: root.model
                delegate: Item {
                    required property int index
                    required property var modelData
                    width: t.implicitWidth + root.itemPadding * 2
                    height: root.itemHeight
                    Text {
                        id: t
                        anchors.centerIn: parent
                        text: modelData
                        font.pixelSize: root.fontSize; font.weight: Font.DemiBold; font.family: "SF Pro Text"
                        color: index === root.currentIndex
                            ? (root.travelling ? root.mutedColor : root.textColor)
                            : hov.hovered ? root.textColor : root.mutedColor
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        onTapped: if (root.currentIndex !== index) { root.currentIndex = index; root.activated(index); }
                    }
                }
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

    // ---------------- линза-подсветка
    // по Repeater, а не по row.children: среди детей строки есть и сам Repeater, и порядок не гарантирован
    readonly property Item cur: currentIndex >= 0 && currentIndex < tabsRep.count ? tabsRep.itemAt(currentIndex) : null
    readonly property real goalX: cur ? 4 + cur.x + cur.width / 2 : 0
    readonly property real goalW: cur ? cur.width : 0
    Spring { id: mx; target: root.goalX; omega: 14; zeta: 0.75 }
    Spring { id: mw; target: root.goalW; omega: 14; zeta: 0.75 }
    readonly property bool travelling: Math.abs(mx.value - goalX) > 2
    Spring { id: press; target: root.travelling ? 1 : 0; omega: 16; zeta: 0.6 }
    Component.onCompleted: Qt.callLater(() => { mx.snap(); mw.snap(); })

    readonly property real p: Math.max(-0.12, Math.min(1.15, press.value))
    GlassSurface {
        visible: root.cur !== null
        width: mw.value * (1 + 0.12 * root.p)
        height: root.itemHeight * (1 + 0.35 * root.p)
        x: mx.value - width / 2
        y: root.height / 2 - height / 2
        backdrop: under
        lens: true
        swell: false
        restFrost: 1
        restRefraction: 6
        lensRefraction: 37
        restHeight: root.itemHeight
        designHeight: root.itemHeight * 1.5
        light: Math.max(1e-4, Math.min(1, press.value))
        press: press.value
        tintColor: root.highlight
        surfaceColor: root.surfaceColor
        dark: root.dark
        shadow: root.dark ? 1 : 0.6
    }

    // Подпись выбранного сегмента поверх матовой подсветки (под линзой видна та, что снизу).
    Text {
        visible: root.cur !== null
        opacity: 1 - Math.max(0, Math.min(1, press.value))
        x: root.cur ? 4 + root.cur.x + (root.cur.width - width) / 2 : 0
        anchors.verticalCenter: parent.verticalCenter
        text: root.currentIndex >= 0 && root.currentIndex < root.model.length ? root.model[root.currentIndex] : ""
        font.pixelSize: root.fontSize; font.weight: Font.DemiBold; font.family: "SF Pro Text"
        color: root.textColor
    }
}
