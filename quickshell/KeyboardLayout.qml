// Текущая раскладка (EN/RU), клик — переключить.
import Quickshell
import Quickshell.Hyprland
import QtQuick

Pill {
    id: root
    property string layout: "EN"
    label: layout

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "activelayout") return;
            const name = event.data.split(",").pop().toLowerCase();
            root.layout = name.startsWith("russian") ? "RU" : name.slice(0, 2).toUpperCase();
        }
    }
    onClicked: Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])
}
