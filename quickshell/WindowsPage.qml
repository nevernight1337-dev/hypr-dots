// Настройки → Окна: прозрачность окон приложений и размытие под ними (как обычно в Hyprland).
// Пишется в ~/.config/hypr/shell-generated.lua (см. Settings.qml), Hyprland перечитывает конфиг.
import Quickshell
import QtQuick
import "glass"

Flickable {
    id: root
    property Item backdrop: null
    contentHeight: col.implicitHeight + 20
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    component Label: Text {
        color: Theme.text; font.family: Theme.font; font.pixelSize: 14
        width: 170; anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    }
    component Value: Text {
        color: Theme.textDim; font.family: Theme.font; font.pixelSize: 13
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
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
            text: Tr.tr("Окна")
            color: Theme.text
            font.family: "SF Pro Display"; font.pixelSize: 28; font.weight: Font.Bold
            topPadding: 8
        }

        GlassCard {
            id: cOp
            backdrop: root.backdrop
            width: parent.width
            height: 190
            radius: 22
            shadow: false
            Column {
                width: parent.width
                spacing: 16
                Text { text: Tr.tr("Прозрачность"); color: Theme.text; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                Row {
                    spacing: 16
                    Label { text: Tr.tr("Активное окно") }
                    GlassSlider {
                        backdrop: cOp.surface; width: 320
                        from: 50; to: 100; stepSize: 1
                        value: Math.round(Settings.winActiveOpacity * 100)
                        onMoved: v => Settings.winActiveOpacity = v / 100
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Value { text: Math.round(Settings.winActiveOpacity * 100) + "%" }
                }
                Row {
                    spacing: 16
                    Label { text: Tr.tr("Неактивные окна") }
                    GlassSlider {
                        backdrop: cOp.surface; width: 320
                        from: 50; to: 100; stepSize: 1
                        value: Math.round(Settings.winInactiveOpacity * 100)
                        onMoved: v => Settings.winInactiveOpacity = v / 100
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Value { text: Math.round(Settings.winInactiveOpacity * 100) + "%" }
                }
                Hint { width: parent.width; text: Tr.tr("100% — непрозрачные. Обычно делают 95–100% активному и 85–92% остальным. Окна на весь экран всегда непрозрачные.") }
            }
        }

        GlassCard {
            id: cBlur
            backdrop: root.backdrop
            width: parent.width
            height: 200
            radius: 22
            shadow: false
            Column {
                width: parent.width
                spacing: 16
                Row {
                    spacing: 16
                    Text { text: Tr.tr("Размытие под окнами"); color: Theme.text; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold; width: 470; anchors.verticalCenter: parent.verticalCenter }
                    GlassSwitch {
                        backdrop: cBlur.surface
                        checked: Settings.winBlur
                        onToggled: v => Settings.winBlur = v
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                Row {
                    spacing: 16
                    opacity: Settings.winBlur ? 1 : 0.4
                    Label { text: Tr.tr("Сила") }
                    GlassSlider {
                        backdrop: cBlur.surface; width: 320
                        from: 1; to: 20; stepSize: 1
                        value: Settings.winBlurSize
                        onMoved: v => Settings.winBlurSize = Math.round(v)
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Value { text: Settings.winBlurSize }
                }
                Row {
                    spacing: 16
                    opacity: Settings.winBlur ? 1 : 0.4
                    Label { text: Tr.tr("Проходы") }
                    GlassSlider {
                        backdrop: cBlur.surface; width: 320
                        from: 1; to: 6; stepSize: 1
                        value: Settings.winBlurPasses
                        onMoved: v => Settings.winBlurPasses = Math.round(v)
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Value { text: Settings.winBlurPasses }
                }
                Hint { width: parent.width; text: Tr.tr("Размытие видно только под полупрозрачными окнами (и меню). Больше проходов — мягче, но тяжелее для видеокарты.") }
            }
        }

        GlassCard {
            id: cEx
            backdrop: root.backdrop
            width: parent.width
            height: 150
            radius: 22
            shadow: false
            Column {
                width: parent.width
                spacing: 12
                Text { text: Tr.tr("Всегда непрозрачные"); color: Theme.text; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                Rectangle {
                    width: parent.width; height: 34; radius: 12
                    color: Theme.ink(0.07)
                    border.color: ex.activeFocus ? Theme.accent : Theme.ink(0.1)
                    TextInput {
                        id: ex
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        text: Settings.winOpaqueApps
                        color: Theme.text; selectionColor: Theme.accent
                        font.family: "Hack Nerd Font Propo"; font.pixelSize: 13
                        clip: true
                        onEditingFinished: Settings.winOpaqueApps = text
                    }
                }
                Hint { width: parent.width; text: Tr.tr("Классы окон через «|» (регулярное выражение): игры и видео не становятся прозрачными. Enter — применить. Класс окна: hyprctl activewindow.") }
            }
        }
    }
}
