// Настройки → Стекло: стиль (жидкое стекло или обычное размытие, как в iOS до 26-й версии),
// матовость, сила размытия и режим эффектов (всегда / упрощать в играх / всегда упрощённо).
import Quickshell
import QtQuick
import QtQuick.Effects
import "glass"

Flickable {
    id: root
    property Item backdrop: null
    contentHeight: col.implicitHeight + 20
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    readonly property var styles: [
        { id: "liquid", name: Tr.tr("Жидкое стекло") }, { id: "blur", name: Tr.tr("Размытие") }
    ]
    readonly property var modes: [
        { id: "full", name: Tr.tr("Всегда") }, { id: "auto", name: Tr.tr("Авто") }, { id: "lite", name: Tr.tr("Упрощённо") }
    ]

    component Label: Text {
        color: Theme.text; font.family: Theme.font; font.pixelSize: 14
        width: 150; anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    }
    component Hint: Text {
        color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
        wrapMode: Text.WordWrap
    }

    Column {
        id: col
        width: root.width
        spacing: 22

        Text {
            text: Tr.tr("Стекло")
            color: Theme.text
            font.family: "SF Pro Display"; font.pixelSize: 28; font.weight: Font.Bold
            topPadding: 8
        }

        // ---------------- образец на обоях
        Item {
            width: parent.width
            height: 190
            Rectangle {   // рамка-маска с круглыми углами
                id: sampleMask
                anchors.fill: parent
                radius: 22
                visible: false
                layer.enabled: true
            }
            Item {
                id: sampleScene
                anchors.fill: parent
                visible: false
                Image {
                    id: wallImg
                    anchors.fill: parent
                    source: Wall.source
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(width * 2, height * 2)
                    asynchronous: true
                }
            }
            MultiEffect {
                anchors.fill: parent
                source: sampleScene
                maskEnabled: true
                maskSource: sampleMask
            }
            // Как остров на панели
            GlassSurface {
                x: 28; y: 26
                width: 200; height: 34
                backdrop: wallImg
                tint: Theme.glassTint
                tintColor: Theme.glassColor
                shadow: 0.6
                swell: false
                Text { anchors.centerIn: parent; text: Tr.tr("сб 12 дек.  02:40"); color: Theme.text; font.family: Theme.font; font.pixelSize: 13; font.weight: Font.Medium }
            }
            // Как раскрытый остров / уведомление
            GlassSurface {
                x: parent.width - width - 28; y: 26
                width: 300; height: 136
                radius: 24
                backdrop: wallImg
                tint: 0.3
                blur: 2.5
                light: 1.5
                saturation: 1.4
                tintColor: Theme.glassDeep
                borderColor: "#ffffff"; borderAlpha: 0.28; borderWidth: 0.6
                swell: false
                Column {
                    x: 18; y: 16; spacing: 4
                    Text { text: "Telegram"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11 }
                    Text { text: Tr.tr("Аня"); color: Theme.text; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.DemiBold }
                    Text { text: Tr.tr("Так выглядит уведомление"); color: Theme.ink(0.75); font.family: Theme.font; font.pixelSize: 13 }
                }
            }
            GlassSurface {
                x: 28; y: 80
                width: 34 * 3 + 16; height: 34
                backdrop: wallImg
                tint: Theme.glassTint
                tintColor: Theme.glassColor
                shadow: 0.6
                swell: false
                Row {
                    anchors.centerIn: parent; spacing: 12
                    Repeater { model: 4; Rectangle { width: index === 0 ? 18 : 10; height: 10; radius: 5; color: index === 0 ? "white" : Theme.ink(0.45) } }
                }
            }
        }

        // ---------------- стиль
        GlassCard {
            id: cStyle
            backdrop: root.backdrop
            width: parent.width
            height: 236 + (Settings.glassStyle === "blur" ? 46 : 0)
            radius: 22
            shadow: false
            Column {
                width: parent.width
                spacing: 14
                Text { text: Tr.tr("Вид стекла"); color: Theme.text; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                GlassTabs {
                    backdrop: cStyle.surface
                    model: root.styles.map(s => s.name)
                    currentIndex: Math.max(0, root.styles.findIndex(s => s.id === Settings.glassStyle))
                    onActivated: i => Settings.glassStyle = root.styles[i].id
                }
                Hint {
                    width: parent.width
                    text: Settings.glassStyle === "blur"
                        ? Tr.tr("Классическое матовое стекло, как в iOS до 26-й версии и в macOS: всё, что под панелью, размыто, без линзы по краям.")
                        : Tr.tr("Жидкое стекло, как в iOS 26: края преломляют то, что под ними, по контуру бегут блики, середина почти прозрачная.")
                }
                Row {
                    spacing: 16
                    Label { text: Tr.tr("Матовость") }
                    GlassSlider {
                        backdrop: cStyle.surface
                        width: 340
                        from: 0; to: 100; stepSize: 1
                        value: Math.round(Settings.glassTint * 100)
                        onMoved: v => Settings.glassTint = v / 100
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text { text: Math.round(Settings.glassTint * 100) + "%"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                }
                Row {
                    visible: Settings.glassStyle === "blur"
                    spacing: 16
                    Label { text: Tr.tr("Размытие") }
                    GlassSlider {
                        backdrop: cStyle.surface
                        width: 340
                        from: 4; to: 48; stepSize: 1
                        value: Settings.blurRadius
                        onMoved: v => Settings.blurRadius = v
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text { text: Math.round(Settings.blurRadius) + " px"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                }
                Hint { width: parent.width; text: Tr.tr("Матовость: 0% — прозрачное, 100% — сплошной тёмный тон. Всё меняется сразу на панели, в острове и всплывашках.") }
            }
        }

        // ---------------- эффекты
        GlassCard {
            id: cFx
            backdrop: root.backdrop
            width: parent.width
            height: 210
            radius: 22
            shadow: false
            Column {
                width: parent.width
                spacing: 14
                Text { text: Tr.tr("Эффекты"); color: Theme.text; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                GlassTabs {
                    backdrop: cFx.surface
                    model: root.modes.map(m => m.name)
                    currentIndex: Math.max(0, root.modes.findIndex(m => m.id === Settings.effects))
                    onActivated: i => Settings.effects = root.modes[i].id
                }
                Hint {
                    width: parent.width
                    text: ({
                        full: Tr.tr("Всё и всегда: волна по экрану при уведомлении, а стекло острова и всплывашек показывает окна под собой."),
                        auto: Tr.tr("Полные эффекты, но когда в фокусе игра (Steam, Dota, CS, Wine) или окно на весь экран — упрощённо."),
                        lite: Tr.tr("Без волны, стекло показывает только обои под собой. Экран не снимается вообще — меньше всего нагрузки.")
                    })[Settings.effects] ?? ""
                }
                Text {
                    color: Theme.fxFull ? "#30d158" : "#ff9f0a"
                    font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium
                    text: Tr.tr("Сейчас: ") + (Theme.fxFull ? Tr.tr("полные эффекты") : Tr.tr("упрощённо"))
                          + (Theme.inGame ? Tr.tr("  ·  игра в фокусе: ") + Theme.activeClass : "")
                }
            }
        }
    }
}
