// Приложение настроек Hyprland — окно Quickshell на жидком стекле.
// Открыть: qs ipc call settings open (или «Настройки Hyprland» в лаунчере).
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Effects
import "glass"

Scope {
    id: app
    property bool shown: false
    property int page: 0
    readonly property var pages: [
        { title: Tr.tr("Обои"), icon: "󰸉" },
        { title: Tr.tr("Стекло"), icon: "󰂵" },
        { title: Tr.tr("Окна"), icon: "󰖯" },
        { title: Tr.tr("Оформление"), icon: "󰏘" },
        { title: Tr.tr("Остров"), icon: "󰝚" },
        { title: Tr.tr("Клавиши"), icon: "󰌌" },
        { title: Tr.tr("Тесты"), icon: "󰙨" }
    ]

    IpcHandler {
        target: "settings"
        function open(): void { app.shown = true; }
        function close(): void { app.shown = false; }
        function toggle(): void { app.shown = !app.shown; }
        function page(n: int): void { app.page = n; app.shown = true; }
    }

    LazyLoader {
        active: app.shown
        FloatingWindow {
            id: win
            title: Tr.tr("Настройки Hyprland")
            implicitWidth: 1000
            implicitHeight: 660
            color: Theme.dark ? "#111214" : "#e8e8ed"
            visible: true
            onVisibleChanged: if (!visible) app.shown = false

            // ---------------- фон окна: размытые обои — его преломляет всё стекло внутри
            Item {
                id: page
                anchors.fill: parent
                Image {
                    id: bgImg
                    anchors.fill: parent
                    source: Wall.source
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(960, 540)
                    asynchronous: true
                    visible: false
                }
                MultiEffect {
                    anchors.fill: parent
                    source: bgImg
                    blurEnabled: true
                    blur: 1
                    blurMax: 48
                    saturation: 0.15
                }
                Rectangle { anchors.fill: parent; color: Theme.dark ? Qt.rgba(0.04, 0.04, 0.05, 0.55) : Qt.rgba(0.95, 0.95, 0.97, 0.78) }
            }

            // ---------------- боковая панель
            GlassCard {
                id: side
                backdrop: page
                x: 12; y: 12
                width: 220
                height: parent.height - 24
                radius: 22
                padding: 10
                shadow: false

                Column {
                    width: parent.width
                    spacing: 4
                    Text {
                        text: Tr.tr("Настройки")
                        color: Theme.text
                        font.family: "SF Pro Display"; font.pixelSize: 20; font.weight: Font.Bold
                        leftPadding: 10; topPadding: 6; bottomPadding: 12
                    }
                    Item {
                        width: parent.width
                        height: app.pages.length * 40
                        // Подсветка выбранного пункта едет пружиной
                        Spring { id: selY; target: app.page * 40; omega: 14; zeta: 0.75 }
                        Rectangle {
                            y: selY.value
                            width: parent.width; height: 36; radius: 12
                            color: Theme.ink(0.12)
                            border.color: Theme.ink(0.08)
                        }
                        Repeater {
                            model: app.pages
                            delegate: Item {
                                required property var modelData
                                required property int index
                                y: index * 40
                                width: parent.width; height: 36
                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: 12; spacing: 10
                                    Text { text: modelData.icon; color: Theme.text; font.family: Theme.fontIcon; font.pixelSize: 17; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: modelData.title; color: Theme.text; font.family: Theme.font; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
                                }
                                HoverHandler { cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: app.page = index }
                            }
                        }
                    }
                }
            }

            // ---------------- содержимое
            Item {
                id: content
                x: side.x + side.width + 24
                y: 12
                width: parent.width - x - 24
                height: parent.height - 24

                WallpapersPage { anchors.fill: parent; visible: app.page === 0; backdrop: page }
                GlassPage { anchors.fill: parent; visible: app.page === 1; backdrop: page }
                WindowsPage { anchors.fill: parent; visible: app.page === 2; backdrop: page }
                AppearancePage { anchors.fill: parent; visible: app.page === 3; backdrop: page }
                IslandPage { anchors.fill: parent; visible: app.page === 4; backdrop: page }
                KeysPage { anchors.fill: parent; visible: app.page === 5; backdrop: page }
                TestsPage { anchors.fill: parent; visible: app.page === 6; backdrop: page }
            }
        }
    }
}
