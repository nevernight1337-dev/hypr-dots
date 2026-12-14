// Демо ядра стекла: запуск — /usr/lib/qt6/bin/qml ~/.config/quickshell/glass/demo/Demo.qml
import QtQuick
import QtQuick.Window
import QtCore
import ".."

Window {
    id: win
    width: 900; height: 560
    visible: true
    color: "#111"
    title: "Liquid Glass — ядро"

    // ---------- то, что под стеклом
    Item {
        id: page
        anchors.fill: parent
        Image {
            anchors.fill: parent
            source: StandardPaths.writableLocation(StandardPaths.HomeLocation) + "/.local/share/hypr-wall/wallpaper.jpg"
            fillMode: Image.PreserveAspectCrop
        }
        Rectangle { x: 90;  y: 120; width: 180; height: 180; radius: 90; color: "#ff9f0a" }
        Rectangle { x: 300; y: 300; width: 260; height: 70;  radius: 16; color: "#0a84ff" }
        Rectangle { x: 620; y: 90;  width: 120; height: 320; radius: 24; color: "#30d158" }
        Text {
            x: 60; y: 40
            text: "Liquid Glass на QML"
            color: "white"; font.pixelSize: 46; font.weight: Font.Bold; font.family: "SF Pro Display"
        }
        Text {
            x: 60; y: 430; width: 780; wrapMode: Text.WordWrap
            text: "Стекло преломляет то, что под ним: текст, фигуры и обои. Наведите и нажмите на кнопку — пружины, вспышка нажатия и блик."
            color: "white"; font.pixelSize: 18; font.family: "SF Pro Text"
        }
    }

    // ---------- стекло
    Item {
        anchors.fill: parent

        // Кнопка-пилюля
        Item {
            id: btn
            x: 230; y: 200; width: 220; height: 64

            Spring { id: press; target: area.pressed ? 1 : 0; Component.onCompleted: use("press") }
            Spring { id: hovX;  target: area.containsMouse ? 1 : 0; Component.onCompleted: use("hoverX") }
            Spring { id: hovY;  target: area.containsMouse ? 1 : 0; Component.onCompleted: use("hoverY") }
            Spring { id: scaleS; target: area.pressed ? 1.08 : area.containsMouse ? 1.04 : 1; Component.onCompleted: { use("press"); snap(1) } }
            // Свет нажатия (GLOW): быстро вспыхивает, держится ≥ 0.2 с, гаснет, расходясь.
            Spring { id: glow; omega: 60; zeta: 1 }
            Spring { id: spread; omega: 5; zeta: 1 }
            // Белый свет под пальцем (LIGHT)
            Spring { id: shine; target: area.pressed ? 1 : 0
                     omega: area.pressed ? 2 * Math.PI / 0.24 : 2 * Math.PI / 0.42
                     zeta: area.pressed ? 0.8 : 1 }
            Timer { id: hold; interval: 200; onTriggered: if (!area.pressed) btn.release() }
            property point at: Qt.point(0, 0)
            function release() { glow.omega = 5.5; glow.target = 0; spread.target = 1; }

            GlassSurface {
                anchors.fill: parent
                backdrop: page
                press: press.value
                hoverX: hovX.value
                hoverY: hovY.value
                glow: glow.value
                glowSpread: spread.value
                glowAt: btn.at
                shine: shine.value
                shineAt: btn.at
                lightMix: area.containsMouse ? 1 : 0
                cursor: Qt.point(area.mouseX, area.mouseY)
            }
            Text {
                anchors.centerIn: parent
                scale: scaleS.value
                text: "Нажми меня"
                color: "white"; font.pixelSize: 19; font.weight: Font.DemiBold; font.family: "SF Pro Text"
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                onPressed: mouse => {
                    btn.at = Qt.point(mouse.x - width / 2, mouse.y - height / 2);
                    spread.snap(0); glow.omega = 60; glow.target = 1; hold.restart();
                }
                onReleased: if (!hold.running) btn.release()
            }
        }

        // Та же кнопка, застывшая в нажатии: видно набухание, вспышку и блик
        GlassSurface {
            x: 230; y: 330; width: 220; height: 64
            backdrop: page
            press: 1
            hoverX: 1; hoverY: 1
            glow: 0.8; glowSpread: 0.1; glowAt: Qt.point(-50, 0)
            shine: 1; shineAt: Qt.point(-50, 0)
            Text { anchors.centerIn: parent; scale: 1.08; text: "Нажата"; color: "white"
                   font.pixelSize: 19; font.weight: Font.DemiBold; font.family: "SF Pro Text" }
        }

        // Карточка (radial, как GlassCard)
        GlassSurface {
            x: 520; y: 160; width: 300; height: 220
            backdrop: page
            bendMode: "radial"
            radius: 28
            swell: false
            tint: 0.62
            blur: 3
            saturation: 1.5
            bendDepth: 0.7
            bendCurve: 12
            dispersion: 0
            light: 0
            shadow: 0
            borderAlpha: 0.45
            borderWidth: 0.95
            outlineAlpha: 0.17
            outlineWidth: 0.1
            Text {
                anchors.fill: parent; anchors.margins: 22
                text: "Карточка\n\nМатовое стекло с изгибом к центру, как GlassCard."
                wrapMode: Text.WordWrap
                color: "white"; font.pixelSize: 16; font.family: "SF Pro Text"
            }
        }

        // Прозрачная линза без матовости (видно преломление)
        GlassSurface {
            x: 80; y: 330; width: 120; height: 120
            backdrop: page
            tint: 0
            magnify: 0.25
        }
    }
}
