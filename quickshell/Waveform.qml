// Маленький эквалайзер, как у Dynamic Island: столбики пляшут под уровень звука.
// PipeWire отдаёт только общий уровень, поэтому «частоты» — это уровень с разной фазой
// и случайностью на каждый столбик; пружины делают движение мягким.
import QtQuick
import "glass"

Row {
    id: root
    property int bars: 5
    property real barW: 3
    property real maxH: 16
    property color color: Settings.mediaTint ? MediaStore.tone : Theme.text
    property bool running: MediaStore.playing
    spacing: 2.5
    height: maxH

    property real t: 0
    Timer {
        interval: 55
        repeat: true
        running: root.running && root.visible
        onTriggered: {
            root.t += 0.055;
            // Пик с выхода обычно 0.1–0.4 — растягиваем, чтобы столбики ходили во всю высоту.
            const lv = Math.min(1, Math.pow(MediaStore.level, 0.5) * 1.5);
            for (let i = 0; i < rep.count; i++) {
                const it = rep.itemAt(i);
                if (!it) continue;
                const wave = 0.5 + 0.5 * Math.sin(root.t * (5 + i * 1.7) + i * 1.3);
                it.spring.target = Math.max(0.12, Math.min(1, lv * (0.35 + 0.45 * wave + 0.35 * Math.random())));
            }
        }
    }
    onRunningChanged: if (!running) for (let i = 0; i < rep.count; i++) rep.itemAt(i).spring.target = 0.12

    Repeater {
        id: rep
        model: root.bars
        Item {
            property alias spring: sp
            width: root.barW
            height: root.maxH
            Spring { id: sp; target: 0.12; omega: 22; zeta: 0.55 }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: Math.max(width, root.maxH * Math.max(0, sp.value))
                radius: width / 2
                color: root.color
            }
        }
    }
}
