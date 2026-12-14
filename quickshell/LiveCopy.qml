// То, что под окном оболочки, для жидкого стекла: обои, а поверх — живые копии окон
// активного стола (каждое окно захватывается отдельно, по протоколу захвата окон).
// Захват именно окон, а не экрана: окна оболочки (layer-shell) в него не попадают,
// поэтому стекло не преломляет само себя и может обновляться каждый кадр.
// Окна захватываются, только пока стекло видно (active) и включены полные эффекты.
// Как и WallpaperCopy, копия в сцене не видна — только сквозь стекло.
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick

Item {
    id: root
    property var screen: null
    property real offsetX: 0
    property real offsetY: 0
    /** Стекло видно — показывать и обновлять окна (иначе — только обои). */
    property bool active: false
    readonly property alias item: under
    readonly property bool liveOn: active && Theme.fxFull

    /** Совместимость: раньше здесь снимался кадр экрана перед раскрытием. */
    function refresh() { if (liveOn || Theme.fxFull) Hyprland.refreshToplevels(); }

    readonly property var monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property int wsId: monitor?.activeWorkspace?.id ?? -1
    readonly property real sx: monitor?.x ?? 0
    readonly property real sy: monitor?.y ?? 0

    // Окна активного стола снизу вверх: обычные, затем плавающие, затем на весь экран;
    // внутри группы — недавно активные выше.
    readonly property var wins: {
        if (!liveOn) return [];
        const list = [];
        for (const t of Hyprland.toplevels.values) {
            const o = t.lastIpcObject;
            if (!o || !o.at || !o.size || o.hidden || o.mapped === false) continue;
            if ((o.workspace?.id ?? -2) !== wsId || !t.wayland) continue;
            list.push(t);
        }
        const rank = t => (t.lastIpcObject.fullscreen ? 2 : t.lastIpcObject.floating ? 1 : 0);
        list.sort((a, b) => rank(a) - rank(b) || b.lastIpcObject.focusHistoryID - a.lastIpcObject.focusHistoryID);
        return list;
    }

    // Положения окон из Hyprland: пока стекло видно — обновляем часто (перетаскивание, анимации).
    Timer {
        interval: 250
        repeat: true
        running: root.liveOn
        triggeredOnStart: true
        onTriggered: Hyprland.refreshToplevels()
    }

    Item {
        id: under
        x: -root.offsetX
        y: -root.offsetY
        width: root.screen ? root.screen.width : 1920
        height: root.screen ? root.screen.height : 1080
        Rectangle { anchors.fill: parent; color: "#1c1c1e" }
        Image {
            anchors.fill: parent
            source: Wall.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize: Qt.size(width, height)
        }
        Repeater {
            model: root.wins
            ScreencopyView {
                required property var modelData
                readonly property var o: modelData.lastIpcObject
                x: o.at[0] - root.sx
                y: o.at[1] - root.sy
                width: o.size[0]
                height: o.size[1]
                captureSource: modelData.wayland
                live: root.liveOn
                paintCursor: false
            }
        }
    }
    ShaderEffectSource { sourceItem: under; hideSource: true; visible: false; width: 1; height: 1 }
}
