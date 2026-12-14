// Громкость: колесо — менять, клик — выключить звук.
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

Pill {
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    icon: muted ? "󰝟" : volume < 0.34 ? "󰕿" : volume < 0.67 ? "󰖀" : "󰕾"
    label: muted ? "" : Math.round(volume * 100) + "%"

    onClicked: if (sink?.audio) sink.audio.muted = !muted
    onWheel: delta => {
        if (!sink?.audio) return;
        sink.audio.volume = Math.max(0, Math.min(1, volume + (delta > 0 ? 0.05 : -0.05)));
    }
}
