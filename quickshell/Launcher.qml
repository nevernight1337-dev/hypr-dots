// Лаунчер программ на жидком стекле (Alt+Space, Ctrl+Shift+Space): поиск по названию,
// описанию и ключевым словам; ↑/↓ — выбор, Enter — запуск, Esc или клик мимо — закрыть.
// Частые программы поднимаются выше (счётчик в ~/.local/state/quickshell/launcher.json).
// Открыть снаружи: qs ipc call launcher toggle
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import "glass"

Scope {
    id: root
    property bool shown: false
    property string query: ""
    property int sel: 0

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.shown ? root.hide() : root.show(); }
        function open(): void { root.show(); }
        function close(): void { root.hide(); }
    }

    function show() { query = ""; sel = 0; shown = true; }
    function hide() { shown = false; }

    // ---- счётчик запусков
    FileView {
        id: usageFile
        path: Quickshell.env("HOME") + "/.local/state/quickshell/launcher.json"
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter(); }
        JsonAdapter { id: usage; property var counts: ({}) }
    }

    // ---- поиск
    function score(e, q) {
        const name = (e.name || "").toLowerCase();
        if (!q) return 1;
        if (name.startsWith(q)) return 100;
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 80;
        if (name.includes(q)) return 60;
        const extra = [e.genericName, e.comment, (e.keywords || []).join(" "), e.id].join(" ").toLowerCase();
        if (extra.includes(q)) return 30;
        // буквы по порядку: «tlg» → Telegram
        let i = 0;
        for (const c of name) if (c === q[i]) i++;
        return i === q.length ? 15 : 0;
    }
    readonly property var results: {
        const q = query.trim().toLowerCase();
        const counts = usage.counts || {};
        const list = [];
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay) continue;
            const s = score(e, q);
            if (s > 0) list.push({ e: e, s: s + Math.min(40, (counts[e.id] || 0) * 4) });
        }
        list.sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name));
        return list.slice(0, 8).map(x => x.e);
    }
    onResultsChanged: sel = 0

    function launch(e) {
        if (!e) return;
        const c = Object.assign({}, usage.counts || {});
        c[e.id] = (c[e.id] || 0) + 1;
        usage.counts = c;
        e.execute();
        hide();
    }

    // ---- окно
    PanelWindow {
        id: win
        visible: root.shown || appear.moving
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        // namespace слоя: по нему плагин находит окно для описаний стекла (GlassSurface.layerNs).
        readonly property string glassNs: GlassStyle.ns("launcher")
        WlrLayershell.namespace: glassNs
        WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        mask: Region { item: root.shown ? panel : null }

        HyprlandFocusGrab {
            windows: [win]
            active: root.shown
            onCleared: root.hide()
        }

        LiveCopy {
            id: under
            screen: win.screen
            active: win.visible && !GlassStyle.compositor
            offsetX: 0; offsetY: 0
        }

        Spring { id: appear; target: root.shown ? 1 : 0; omega: root.shown ? 16 : 24; zeta: root.shown ? 0.78 : 1 }

        Item {
            id: panel
            width: 620
            height: 64 + (root.results.length > 0 ? root.results.length * 52 + 14 : 0)
            x: (parent.width - width) / 2
            y: parent.height * 0.22
            opacity: Math.min(1, appear.value * 1.6)
            scale: 0.94 + 0.06 * appear.value
            transformOrigin: Item.Top

            Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            GlassSurface {
                id: glass
                anchors.fill: parent
                backdrop: under.item
                radius: 26
                // Матовее острова: под списком часто текст окон, он не должен спорить со списком.
                tint: 0.55
                blur: 6
                light: 1.5
                saturation: 1.4
                tintColor: Theme.glassDeep
                borderColor: "#ffffff"; borderAlpha: 0.28; borderWidth: 0.6
                swell: false
                follow: true
            }

            // поле поиска
            Text {
                x: 22; y: 20
                text: "󰍉"
                color: Theme.textDim
                font.family: Theme.fontIcon; font.pixelSize: 20
            }
            TextInput {
                id: input
                x: 54; y: 18
                width: parent.width - 76
                height: 28
                text: root.query
                onTextChanged: root.query = text
                focus: root.shown
                color: Theme.text
                selectionColor: Theme.accent
                font.family: Theme.font; font.pixelSize: 20
                verticalAlignment: TextInput.AlignVCenter
                Text {
                    visible: !input.text
                    anchors.verticalCenter: parent.verticalCenter
                    text: Tr.tr("Поиск программ")
                    color: Theme.ink(0.38)
                    font: input.font
                }
                Keys.onEscapePressed: root.hide()
                Keys.onDownPressed: root.sel = Math.min(root.results.length - 1, root.sel + 1)
                Keys.onUpPressed: root.sel = Math.max(0, root.sel - 1)
                Keys.onTabPressed: root.sel = (root.sel + 1) % Math.max(1, root.results.length)
                Keys.onReturnPressed: root.launch(root.results[root.sel])
                Keys.onEnterPressed: root.launch(root.results[root.sel])
                Connections {
                    target: root
                    function onShownChanged() { if (root.shown) { input.text = ""; input.forceActiveFocus(); } }
                }
            }

            Rectangle {
                visible: root.results.length > 0
                x: 16; y: 63; width: parent.width - 32; height: 1
                color: Theme.ink(0.08)
            }

            // выделение едет пружиной
            Spring { id: hl; target: 72 + root.sel * 52; omega: 26; zeta: 0.82 }
            Rectangle {
                visible: root.results.length > 0
                x: 10; y: hl.value
                width: parent.width - 20; height: 48
                radius: 16
                color: Theme.ink(0.12)
                border.color: Theme.ink(0.10)
            }

            Column {
                x: 10; y: 72
                width: parent.width - 20
                Repeater {
                    model: root.results
                    delegate: Item {
                        id: row
                        required property var modelData
                        required property int index
                        width: parent.width
                        height: 52
                        IconImage {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 32
                            source: Quickshell.iconPath(row.modelData.icon, "application-x-executable")
                        }
                        Column {
                            x: 56
                            width: parent.width - 70
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1
                            Text {
                                width: parent.width
                                text: row.modelData.name
                                color: Theme.text
                                font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Medium
                                elide: Text.ElideRight
                            }
                            Text {
                                visible: text !== ""
                                width: parent.width
                                text: row.modelData.genericName || row.modelData.comment || ""
                                color: Theme.textDim
                                font.family: Theme.font; font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.sel = row.index
                            onClicked: root.launch(row.modelData)
                        }
                    }
                }
            }
        }
    }
}
