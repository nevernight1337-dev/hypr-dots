// Полка в средней панели: плитки окон, файлов, картинок, ссылок и текста.
//   щелчок — окно вернуть / файл и ссылку открыть / текст скопировать;
//   правая кнопка — файл показать в Dolphin, ссылку скопировать;
//   ✕ — убрать с полки (окно — вернуть); перетащить — в любую программу.
// Положить: перетащить сюда или на свёрнутый остров; окно — Super+D.
import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "glass"

Rectangle {
    id: root
    property Item backdrop: null
    implicitHeight: col.implicitHeight + 20
    radius: 16
    color: drop.containsDrag ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : Theme.ink(0.06)
    border.color: drop.containsDrag ? Theme.accent : Theme.ink(0.08)
    border.width: drop.containsDrag ? 1.5 : 1
    Behavior on color { ColorAnimation { duration: 150 } }

    readonly property var model: ShelfStore.windows.map(w => Object.assign({ kind: "window", name: w.title }, w)).concat(ShelfStore.items)

    DropArea {
        id: drop
        anchors.fill: parent
        onDropped: drop => { if (ShelfStore.addDrop(drop)) drop.accept(Qt.CopyAction); }
    }

    ColumnLayout {
        id: col
        x: 12; y: 10
        width: parent.width - 24
        spacing: 8
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: Tr.tr("Полка") + (ShelfStore.count ? "  " + ShelfStore.count : "") + (ShelfStore.busy ? Tr.tr("  · сохраняю…") : "")
                color: Theme.text
                font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
            GlassButton {
                visible: ShelfStore.count > 0
                backdrop: root.backdrop; text: Tr.tr("Очистить"); height: 24; fontSize: 11; tint: 0.25; pull: false
                onClicked: ShelfStore.clear()
            }
        }
        Text {
            visible: ShelfStore.count === 0
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: drop.containsDrag ? Tr.tr("Отпустите — положу на полку")
                                    : Tr.tr("Перетащите сюда файлы, картинки, ссылки или текст (можно и на свёрнутый остров). Окно — Super+D.")
            color: Theme.textDim
            font.family: Theme.font; font.pixelSize: 12
        }
        Flow {
            visible: ShelfStore.count > 0
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: root.model
                delegate: Item {
                    id: tile
                    required property var modelData
                    readonly property string kind: modelData.kind
                    readonly property bool isWin: kind === "window"
                    width: 76; height: 82

                    // Перетаскивание наружу: файл — как из файлового менеджера, ссылка — адрес, текст — текст.
                    Drag.active: ma.drag.active && !tile.isWin
                    Drag.dragType: Drag.Automatic
                    Drag.supportedActions: Qt.CopyAction | Qt.MoveAction | Qt.LinkAction
                    Drag.mimeData: tile.isWin ? ({}) : ShelfStore.mime(tile.modelData)
                    Drag.imageSource: ShelfStore.isImage(tile.modelData) ? ShelfStore.url(tile.modelData.path) : ""
                    Drag.hotSpot: Qt.point(24, 24)
                    // Файл перенесли (не скопировали) — на полке он больше не нужен.
                    Drag.onDragFinished: action => { if (action === Qt.MoveAction && tile.kind === "file") ShelfStore.removeItem(tile.modelData); }
                    Item { id: proxy }

                    Rectangle {
                        anchors.fill: parent
                        radius: 12
                        color: ma.containsMouse ? Theme.ink(0.10) : "transparent"
                    }
                    Item {
                        id: pic
                        width: 44; height: 44
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 6
                        Image {
                            id: thumb
                            anchors.fill: parent
                            visible: ShelfStore.isImage(tile.modelData) && status === Image.Ready
                            source: ShelfStore.isImage(tile.modelData) ? ShelfStore.url(tile.modelData.path) : ""
                            sourceSize: Qt.size(88, 88)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        IconImage {
                            anchors.fill: parent
                            visible: !thumb.visible
                            source: tile.isWin ? ShelfStore.windowIcon(tile.modelData)
                                               : Quickshell.iconPath(ShelfStore.icon(tile.modelData), "text-x-generic")
                        }
                        // Окно на полке — маленькая метка «свёрнуто»
                        Rectangle {
                            visible: tile.isWin
                            width: 16; height: 16; radius: 8
                            x: parent.width - 12; y: parent.height - 12
                            color: Theme.accent
                            Text { anchors.centerIn: parent; text: "↑"; color: "white"; font.pixelSize: 10; font.weight: Font.Bold }
                        }
                    }
                    Text {
                        anchors.top: pic.bottom; anchors.topMargin: 4
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - 6
                        horizontalAlignment: Text.AlignHCenter
                        text: tile.modelData.name
                        color: Theme.text
                        font.family: Theme.font; font.pixelSize: 10
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.WrapAnywhere
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                        drag.target: tile.isWin ? null : proxy
                        drag.threshold: 6
                        onClicked: mouse => {
                            if (tile.isWin) ShelfStore.restoreWindow(tile.modelData.address);
                            else if (mouse.button === Qt.RightButton) ShelfStore.reveal(tile.modelData);
                            else ShelfStore.activate(tile.modelData);
                        }
                        onReleased: { proxy.x = 0; proxy.y = 0; }
                    }
                    // ✕ — убрать с полки (окно — вернуть на стол)
                    Rectangle {
                        visible: ma.containsMouse || xMa.containsMouse
                        width: 18; height: 18; radius: 9
                        x: parent.width - 20; y: 2
                        color: Theme.dark ? "#3a3a3c" : "#d1d1d6"
                        Text { anchors.centerIn: parent; text: "✕"; color: Theme.text; font.pixelSize: 9 }
                        MouseArea {
                            id: xMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: tile.isWin ? ShelfStore.restoreWindow(tile.modelData.address) : ShelfStore.removeItem(tile.modelData)
                        }
                    }
                }
            }
        }
    }
}
