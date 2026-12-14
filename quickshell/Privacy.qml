// Индикатор «что сейчас снимает тебя» — как цветные точки в iOS: красный — экран показывается
// (стрим, демонстрация в Discord/OBS через портал), оранжевый — микрофон, зелёный — камера.
// Данные — связи PipeWire: кто (поток приложения) к чему (экран портала, микрофон, камера) подключён.
// При наведении — какие приложения.
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Effects

Row {
    id: root
    spacing: 7

    // Свойства узлов (media.class и т.п.) приходят только у «привязанных» узлов.
    PwObjectTracker { objects: Pipewire.nodes.values }

    // Микрофон — по связям PipeWire (поток приложения ← настоящий микрофон, не виртуальный).
    // Видеосвязи Quickshell не отслеживает, поэтому экран и камера — по узлам: узел портала
    // (xdg-desktop-portal-*) существует, только пока идёт демонстрация, а лишние видеопотоки
    // приложений сверх числа демонстраций — это камера.
    readonly property var state: {
        const r = { screen: [], mic: [], cam: [] };
        const add = (list, app) => { if (!list.includes(app)) list.push(app); };
        const appOf = n => { const p = n.properties || {}; return p["application.name"] || p["node.description"] || n.name || "?"; };
        for (const l of Pipewire.links.values) {
            const s = l.source, t = l.target;
            if (!s || !t || !t.isStream) continue;
            if (((t.properties || {})["media.class"] || "").startsWith("Stream/Input/Audio")
                && (s.properties || {})["media.class"] === "Audio/Source")
                add(r.mic, appOf(t));
        }
        let portals = 0;
        const viewers = [];
        for (const n of Pipewire.nodes.values) {
            const c = (n.properties || {})["media.class"] || "";
            if (c === "Video/Source" && (n.name || "").includes("portal")) portals++;
            else if (c.startsWith("Stream/Input/Video")) viewers.push(appOf(n));
        }
        if (portals > 0) for (const a of viewers.slice(0, portals)) add(r.screen, a);
        for (const a of viewers.slice(portals)) add(r.cam, a);
        if (portals > 0 && r.screen.length === 0) add(r.screen, "?");
        return r;
    }
    readonly property bool active: state.screen.length + state.mic.length + state.cam.length > 0
    property bool expanded: false

    component Dot: Row {
        id: dot
        required property string icon
        required property color tone
        required property var apps
        required property string what
        visible: apps.length > 0
        spacing: 5
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Item {
            width: 18; height: 18
            anchors.verticalCenter: parent.verticalCenter
            Rectangle {   // мягкое свечение-пульс
                anchors.centerIn: parent
                width: 18; height: 18; radius: 9
                color: dot.tone
                SequentialAnimation on opacity {
                    running: dot.visible; loops: Animation.Infinite
                    NumberAnimation { from: 0.38; to: 0.16; duration: 1100; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 0.16; to: 0.38; duration: 1100; easing.type: Easing.InOutSine }
                }
            }
            Image {
                id: img
                anchors.centerIn: parent
                width: 12; height: 12
                sourceSize: Qt.size(24, 24)
                source: "file:///usr/share/icons/Adwaita/symbolic/" + dot.icon + ".svg"
                visible: false
            }
            MultiEffect {
                anchors.fill: img
                source: img
                brightness: 1
                colorization: 1
                colorizationColor: Qt.lighter(dot.tone, 1.25)
            }
        }
        Text {
            visible: root.expanded
            anchors.verticalCenter: parent.verticalCenter
            text: dot.what + ": " + dot.apps.join(", ")
            color: Theme.text
            font.pixelSize: 12
        }
    }

    Dot { icon: "status/screen-shared-symbolic";        tone: "#ff453a"; apps: root.state.screen; what: Tr.tr("Экран") }
    Dot { icon: "devices/audio-input-microphone-symbolic"; tone: "#ff9f0a"; apps: root.state.mic;    what: Tr.tr("Микрофон") }
    Dot { icon: "devices/camera-web-symbolic";           tone: "#30d158"; apps: root.state.cam;    what: Tr.tr("Камера") }
}
