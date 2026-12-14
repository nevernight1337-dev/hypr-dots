// Демо компонентов: /usr/lib/qt6/bin/qml ~/.config/quickshell/glass/demo/Components.qml
import QtQuick
import QtQuick.Window
import QtCore
import ".."

Window {
    width: 900; height: 600
    visible: true
    color: "#17181c"
    title: "Liquid Glass — компоненты"

    Item {
        id: page
        anchors.fill: parent
        Image {
            anchors.fill: parent
            source: StandardPaths.writableLocation(StandardPaths.HomeLocation) + "/.local/share/hypr-wall/wallpaper.jpg"
            fillMode: Image.PreserveAspectCrop
        }
        Rectangle { x: 40; y: 300; width: 160; height: 160; radius: 80; color: "#ff9f0a" }
    }

    // Кнопки поверх обоев
    Row {
        x: 40; y: 40; spacing: 16
        GlassButton { backdrop: page; text: "Обычная"; height: 48 }
        GlassButton { backdrop: page; text: "Акцент"; height: 48; material: "tinted"; tintColor: "#3291FF" }
        GlassButton { backdrop: page; text: "Прозрачная"; height: 48; tint: 0.1 }
        GlassButton { backdrop: page; text: "✕"; height: 48; width: 48 }
    }

    // Карточка-панель с контролами
    GlassCard {
        id: card
        backdrop: page
        x: 120; y: 140; width: 640; height: 400
        Column {
            spacing: 22
            Text { text: "Настройки"; color: "white"; font.pixelSize: 26; font.weight: Font.Bold; font.family: "SF Pro Display" }
            GlassTabs { backdrop: card.surface; model: ["Общие", "Обои", "Панель", "Клавиши"] }
            Row {
                spacing: 14
                GlassSwitch { backdrop: card.surface; checked: true; anchors.verticalCenter: parent.verticalCenter }
                Text { text: "Жидкое стекло в панели"; color: "white"; font.pixelSize: 15; font.family: "SF Pro Text"; anchors.verticalCenter: parent.verticalCenter }
            }
            Row {
                spacing: 14
                GlassSwitch { backdrop: card.surface; anchors.verticalCenter: parent.verticalCenter }
                Text { text: "Тёмная тема"; color: "white"; font.pixelSize: 15; font.family: "SF Pro Text"; anchors.verticalCenter: parent.verticalCenter }
            }
            Row {
                spacing: 24
                GlassCheckbox { backdrop: card.surface; text: "Звук"; checked: true }
                GlassCheckbox { backdrop: card.surface; text: "Уведомления" }
                GlassCheckbox { backdrop: card.surface; text: "Круглый"; circle: true; checked: true }
            }
            Row {
                spacing: 14
                Text { text: "Громкость"; color: "white"; font.pixelSize: 15; font.family: "SF Pro Text"; anchors.verticalCenter: parent.verticalCenter }
                GlassSlider { backdrop: card.surface; width: 380; value: 60; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
