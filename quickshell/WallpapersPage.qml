// Настройки → Обои: текущие обои, папки с картинками, выбор кликом.
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import Qt.labs.folderlistmodel
import "glass"

Flickable {
    id: root
    property Item backdrop: null
    contentHeight: col.height + 20
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    readonly property string wallTool: Quickshell.env("HOME") + "/.local/bin/hypr-wall"
    property string selected: ""
    FileView {
        path: Quickshell.env("HOME") + "/.local/share/hypr-wall/source"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.selected = text().trim()
    }
    function apply(path) { root.selected = path; Quickshell.execDetached([wallTool, path]); }

    Process {
        id: pickDir
        command: ["zenity", "--file-selection", "--directory", Tr.tr("--title=Папка с обоями")]
        stdout: StdioCollector { onStreamFinished: Settings.addDir(text.trim()) }
    }

    Column {
        id: col
        width: root.width
        spacing: 18

        Text {
            text: Tr.tr("Обои")
            color: Theme.text
            font.family: "SF Pro Display"; font.pixelSize: 28; font.weight: Font.Bold
            topPadding: 8
        }

        // ---- текущие
        Row {
            spacing: 18
            ClippingRectangle {
                width: 320; height: 180; radius: 16
                color: "#222"
                border.color: Theme.ink(0.15); border.width: 1
                Image {
                    anchors.fill: parent
                    source: Wall.source
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(640, 360)
                    asynchronous: true
                }
            }
            Column {
                spacing: 10
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: root.selected !== "" ? root.selected.split("/").pop() : Tr.tr("Текущие обои")
                    color: Theme.text
                    font.family: Theme.font; font.pixelSize: 15; font.weight: Font.DemiBold
                    width: 300; elide: Text.ElideMiddle
                }
                Text {
                    text: root.selected !== "" ? root.selected : Wall.path
                    color: Theme.textDim
                    font.family: Theme.font; font.pixelSize: 12
                    width: 300; elide: Text.ElideMiddle
                }
                Row {
                    spacing: 10
                    GlassButton { backdrop: root.backdrop; text: Tr.tr("Выбрать файл…"); height: 34; fontSize: 13; tint: 0.3
                                  onClicked: Quickshell.execDetached([root.wallTool, "--pick"]) }
                    GlassButton { backdrop: root.backdrop; text: Tr.tr("Добавить папку…"); height: 34; fontSize: 13; tint: 0.3
                                  onClicked: pickDir.running = true }
                }
            }
        }

        // ---- папки
        Repeater {
            model: Settings.wallpaperDirs
            delegate: Column {
                id: section
                required property string modelData
                width: col.width
                spacing: 10

                FolderListModel {
                    id: files
                    folder: "file://" + section.modelData
                    nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.PNG"]
                    showDirs: false
                    sortField: FolderListModel.Name
                }

                Row {
                    spacing: 10
                    Text {
                        text: section.modelData.split("/").pop() || section.modelData
                        color: Theme.text
                        font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: Tr.plural(files.count, "картинка", "картинки", "картинок", "image", "images")
                        color: Theme.textDim
                        font.family: Theme.font; font.pixelSize: 12
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: Tr.tr("убрать")
                        color: rm.hovered ? "#ff6b6b" : Theme.textDim
                        font.family: Theme.font; font.pixelSize: 12
                        anchors.verticalCenter: parent.verticalCenter
                        HoverHandler { id: rm; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Settings.removeDir(section.modelData) }
                    }
                }

                Flow {
                    width: parent.width
                    spacing: 12
                    Repeater {
                        model: files
                        delegate: Item {
                            id: thumb
                            required property string filePath
                            required property string fileName
                            readonly property bool current: filePath === root.selected
                            width: 172; height: 104
                            Spring { id: zoom; target: hov.hovered ? 1.05 : 1; omega: 17; zeta: 0.5; Component.onCompleted: snap() }
                            ClippingRectangle {
                                anchors.fill: parent
                                scale: zoom.value
                                radius: 12
                                color: "#222"
                                border.width: thumb.current ? 3 : 1
                                border.color: thumb.current ? Theme.accent : Theme.ink(0.12)
                                Image {
                                    anchors.fill: parent
                                    source: "file://" + thumb.filePath
                                    fillMode: Image.PreserveAspectCrop
                                    sourceSize: Qt.size(344, 208)
                                    asynchronous: true
                                    cache: true
                                }
                            }
                            HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: root.apply(thumb.filePath) }
                        }
                    }
                }
                Text {
                    visible: files.count === 0
                    text: Tr.tr("Здесь нет картинок (или папка недоступна)")
                    color: Theme.textDim
                    font.family: Theme.font; font.pixelSize: 13
                }
            }
        }
    }
}
