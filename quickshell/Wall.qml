// Текущие обои (их ставит hypr-wall): путь и счётчик смен, чтобы стекло перечитало картинку.
pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: wall
    property string path: ""
    property int version: 0
    readonly property url source: path === "" ? "" : "file://" + path + "?v=" + version

    FileView {
        path: Quickshell.env("HOME") + "/.local/share/hypr-wall/current"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { wall.path = text().trim(); wall.version++; }
    }
}
