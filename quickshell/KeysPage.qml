// Настройки → Клавиши: шпаргалка по сочетаниям Hyprland (из ~/.config/hypr/hyprland.lua).
import QtQuick
import "glass"

Flickable {
    id: root
    property Item backdrop: null
    contentHeight: col.height + 20
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    readonly property var groups: [
        { name: Tr.tr("Приложения"), keys: [
            ["Super + W", Tr.tr("Терминал (Ghostty)")], ["Super + Enter", Tr.tr("Терминал")], ["Alt + Space", Tr.tr("Лаунчер")],
            ["Super + E", Tr.tr("Файлы")], ["Super + B", "Firefox"], ["Super + Shift + V", Tr.tr("История буфера")],
            ["Super + N", Tr.tr("Календарь и уведомления")] ] },
        { name: Tr.tr("Окна"), keys: [
            ["Super + Q / Alt + F4", Tr.tr("Закрыть")], ["Super + F", Tr.tr("Во весь экран")], ["Super + M", Tr.tr("Развернуть")],
            ["Super + V", Tr.tr("Плавающее / плитка")], ["Super + J", Tr.tr("Повернуть разбиение")], ["Alt + Tab", Tr.tr("Следующее окно")],
            [Tr.tr("Super + стрелки"), Tr.tr("Фокус")], [Tr.tr("Super + Shift + стрелки"), Tr.tr("Передвинуть окно")],
            [Tr.tr("Super + мышь"), Tr.tr("Тащить (ЛКМ) / размер (ПКМ)")] ] },
        { name: Tr.tr("Рабочие столы"), keys: [
            ["Super + 1…9", Tr.tr("Перейти на стол")], ["Ctrl + F1…F4", Tr.tr("Перейти на стол")],
            ["Super + Shift + 1…9", Tr.tr("Перенести окно на стол")], ["Ctrl + Shift + F1…F4", Tr.tr("Перенести окно на стол")],
            ["Ctrl + Shift + ← / →", Tr.tr("Перенести окно на соседний стол")], ["Super + Ctrl + ← / →", Tr.tr("Соседний стол")],
            ["Super + S", Tr.tr("Блокнот (скрытый стол)")], ["Super + Alt + S", Tr.tr("Убрать окно в блокнот")], ["Super + D", Tr.tr("Окно на полку (вернуть — щелчком на полке)")] ] },
        { name: Tr.tr("Система"), keys: [
            ["Super + Shift + S", Tr.tr("Снимок области сразу в буфер")],
        ["Print", Tr.tr("Снимок области с редактором")],
        ["Super + I", Tr.tr("Настройки оболочки")], ["Shift + Print", Tr.tr("Снимок экрана")], ["Super + Shift + C", Tr.tr("Пипетка")],
            ["Super + L", Tr.tr("Заблокировать")], ["Super + Esc", Tr.tr("Меню выхода")], ["Alt + Shift", Tr.tr("Сменить раскладку")], ["Ctrl + Alt + Del", Tr.tr("Выйти из Hyprland")] ] }
    ]

    Column {
        id: col
        width: root.width
        spacing: 18
        Text {
            text: Tr.tr("Клавиши")
            color: Theme.text
            font.family: "SF Pro Display"; font.pixelSize: 28; font.weight: Font.Bold
            topPadding: 8
        }
        Repeater {
            model: root.groups
            delegate: GlassCard {
                required property var modelData
                backdrop: root.backdrop
                width: col.width
                height: list.implicitHeight + 40
                radius: 20
                shadow: false
                Column {
                    id: list
                    width: parent.width
                    spacing: 8
                    Text { text: modelData.name; color: Theme.text; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.DemiBold; bottomPadding: 4 }
                    Repeater {
                        model: modelData.keys
                        delegate: Row {
                            required property var modelData
                            spacing: 12
                            Rectangle {
                                width: 210; height: 24; radius: 7
                                color: Theme.ink(0.08)
                                border.color: Theme.ink(0.12)
                                Text { anchors.centerIn: parent; text: modelData[0]; color: Theme.text; font.family: Theme.font; font.pixelSize: 12; font.weight: Font.Medium }
                            }
                            Text { text: modelData[1]; color: Theme.ink(0.8); font.family: Theme.font; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                }
            }
        }
    }
}
