// Настройки → Оформление: анимация смены обоев. (Стекло — на своей странице, GlassPage.)
import Quickshell
import QtQuick
import "glass"

Item {
    id: root
    property Item backdrop: null
    readonly property var transitions: [
        { id: "grow", name: Tr.tr("Рост") }, { id: "wave", name: Tr.tr("Волна") },
        { id: "fade", name: Tr.tr("Растворение") }, { id: "outer", name: Tr.tr("Наплыв") }
    ]

    Column {
        width: parent.width
        spacing: 22

        Text {
            text: Tr.tr("Оформление")
            color: Theme.text
            font.family: "SF Pro Display"; font.pixelSize: 28; font.weight: Font.Bold
            topPadding: 8
        }

        GlassCard {
            id: cTheme
            backdrop: root.backdrop
            width: parent.width
            height: themeCol.implicitHeight + 2 * padding
            radius: 22
            shadow: false
            Column {
                id: themeCol
                width: parent.width
                spacing: 14
                Text { text: Tr.tr("Тема"); color: Theme.text; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                GlassTabs {
                    backdrop: cTheme.surface
                    model: [Tr.tr("Тёмная"), Tr.tr("Светлая")]
                    currentIndex: Settings.theme === "light" ? 1 : 0
                    onActivated: i => Settings.theme = i === 1 ? "light" : "dark"
                }
                Text { text: Tr.tr("Язык"); color: Theme.text; font.family: Theme.font; font.pixelSize: 14; topPadding: 4 }
                GlassTabs {
                    backdrop: cTheme.surface
                    model: [Tr.tr("Авто"), "Русский", "English"]
                    currentIndex: ["auto", "ru", "en"].indexOf(Settings.language) < 0 ? 0 : ["auto", "ru", "en"].indexOf(Settings.language)
                    onActivated: i => Settings.language = ["auto", "ru", "en"][i]
                }
                Text { text: Tr.tr("Акцент"); color: Theme.text; font.family: Theme.font; font.pixelSize: 14; topPadding: 4 }
                Row {
                    spacing: 12
                    Repeater {
                        // цвета системы Apple: синий, фиолетовый, розовый, красный, оранжевый, жёлтый, зелёный, бирюзовый, графит
                        model: ["#0a84ff", "#bf5af2", "#ff375f", "#ff453a", "#ff9f0a", "#ffd60a", "#30d158", "#64d2ff", "#8e8e93"]
                        delegate: Rectangle {
                            required property string modelData
                            width: 28; height: 28; radius: 14
                            color: modelData
                            border.width: Settings.accent === modelData ? 3 : 0
                            border.color: Theme.text
                            scale: tapA.pressed ? 0.9 : (hovA.hovered ? 1.1 : 1)
                            Behavior on scale { NumberAnimation { duration: 120 } }
                            HoverHandler { id: hovA; cursorShape: Qt.PointingHandCursor }
                            TapHandler { id: tapA; onTapped: Settings.accent = parent.modelData }
                        }
                    }
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: Tr.tr("Светлая тема меняет стекло острова, панели, всплывашек, лаунчера и этого окна. Меню выхода остаётся тёмным.")
                    color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
                }
            }
        }

        GlassCard {
            id: card2
            backdrop: root.backdrop
            width: parent.width
            height: 120
            radius: 22
            shadow: false
            Column {
                spacing: 14
                Text { text: Tr.tr("Смена обоев"); color: Theme.text; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                GlassTabs {
                    backdrop: card2.surface
                    model: root.transitions.map(t => t.name)
                    currentIndex: Math.max(0, root.transitions.findIndex(t => t.id === Settings.transition))
                    onActivated: i => {
                        Settings.transition = root.transitions[i].id;
                        Quickshell.execDetached(["sh", "-c", "echo " + root.transitions[i].id + " > \"$HOME/.local/share/hypr-wall/transition\""]);
                    }
                }
            }
        }
    }
}
