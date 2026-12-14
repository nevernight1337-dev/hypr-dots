// «Сейчас играет»: обложка, название, исполнитель, прогресс и кнопки.
// В острове — при смене трека и в панели Super+N.
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "glass"

ColumnLayout {
    id: root
    property Item backdrop: null
    readonly property var p: MediaStore.player
    spacing: 10

    // Позиция: у части плееров (веб-плееры) Quickshell после смены трека считает её неверно,
    // поэтому спрашиваем у playerctl раз в секунду, пока полоску видно.
    property real pos: 0
    readonly property string busName: (root.p?.dbusName ?? "").replace("org.mpris.MediaPlayer2.", "")
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: root.visible && root.busName !== ""
        onTriggered: if (!posProc.running) posProc.running = true
    }
    Process {
        id: posProc
        command: ["playerctl", "-p", root.busName, "position"]
        stdout: StdioCollector { onStreamFinished: { const v = parseFloat(text); if (!isNaN(v)) root.pos = v; } }
    }
    Connections { target: MediaStore; function onKeyChanged() { root.pos = 0; } }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Item {
            implicitWidth: 56; implicitHeight: 56
            Image {
                id: art
                anchors.fill: parent
                source: MediaStore.art
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(112, 112)
                asynchronous: true
                visible: false
            }
            Rectangle { id: artMask; anchors.fill: parent; radius: 12; visible: false; layer.enabled: true }
            MultiEffect { anchors.fill: art; source: art; maskEnabled: true; maskSource: artMask; visible: art.status === Image.Ready }
            Rectangle {
                anchors.fill: parent; radius: 12
                visible: art.status !== Image.Ready
                color: Theme.ink(0.08)
                Text { anchors.centerIn: parent; text: "♪"; color: Theme.textDim; font.pixelSize: 24 }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.fillWidth: true
                text: MediaStore.title
                color: Theme.text
                font.family: Theme.font; font.pixelSize: 15; font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: MediaStore.artist || (root.p?.identity ?? "")
                color: Theme.textDim
                font.family: Theme.font; font.pixelSize: 13
                elide: Text.ElideRight
            }
        }
        Waveform { Layout.alignment: Qt.AlignVCenter; maxH: 20; bars: 5; barW: 3.5 }
    }

    // прогресс
    ColumnLayout {
        visible: (root.p?.lengthSupported ?? false) && (root.p?.length ?? 0) > 0
        Layout.fillWidth: true
        spacing: 3
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 4
            radius: 2
            color: Theme.ink(0.14)
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.pos / Math.max(1, root.p?.length ?? 1)))
                height: parent.height; radius: 2
                color: Settings.mediaTint && MediaStore.toned ? MediaStore.tone : Theme.ink(0.85)
                Behavior on color { ColorAnimation { duration: 400 } }
            }
            MouseArea {
                anchors.fill: parent; anchors.margins: -6
                enabled: root.p?.canSeek ?? false
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => { root.p.position = root.p.length * Math.max(0, Math.min(1, (mouse.x - 6) / (width - 12))); root.pos = root.p.position; }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Text { text: root.fmt(root.pos); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 10; font.features: { "tnum": 1 } }
            Item { Layout.fillWidth: true }
            Text { text: "−" + root.fmt(Math.max(0, (root.p?.length ?? 0) - root.pos)); color: Theme.textDim; font.family: Theme.font; font.pixelSize: 10; font.features: { "tnum": 1 } }
        }
    }
    function fmt(s) { s = Math.floor(s); return Math.floor(s / 60) + ":" + (s % 60 < 10 ? "0" : "") + (s % 60); }

    // кнопки
    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 14
        GlassButton {
            backdrop: root.backdrop; text: "⏮"; width: 38; height: 38; fontSize: 15; tint: 0.25
            enabled: root.p?.canGoPrevious ?? false
            onClicked: root.p.previous()
        }
        GlassButton {
            backdrop: root.backdrop; text: MediaStore.playing ? "⏸" : "▶"; width: 46; height: 46; fontSize: 18
            material: "tinted"; tintColor: Settings.mediaTint ? MediaStore.tone : Theme.accent; tint: 0.45
            onClicked: root.p.togglePlaying()
        }
        GlassButton {
            backdrop: root.backdrop; text: "⏭"; width: 38; height: 38; fontSize: 15; tint: 0.25
            enabled: root.p?.canGoNext ?? false
            onClicked: root.p.next()
        }
    }
}
