// Настройки оболочки: ~/.config/hypr/shell-settings.json. Меняются из приложения настроек,
// панель и стекло подхватывают их сразу.
pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    // Папка «Изображения» по XDG (~/.config/user-dirs.dirs): у кого-то Pictures, у кого-то Изображения.
    FileView { id: userDirs; path: root.home + "/.config/user-dirs.dirs"; blockLoading: true; printErrors: false }
    readonly property string picturesDir: {
        const m = (userDirs.text() || "").match(/^XDG_PICTURES_DIR="([^"]+)"/m);
        return m ? m[1].replace("$HOME", root.home) : root.home + "/Pictures";
    }
    property alias wallpaperDirs: adapter.wallpaperDirs
    property alias glassTint: adapter.glassTint
    property alias transition: adapter.transition
    property alias glassStyle: adapter.glassStyle
    property alias blurRadius: adapter.blurRadius
    property alias effects: adapter.effects
    property alias winBlur: adapter.winBlur
    property alias winBlurSize: adapter.winBlurSize
    property alias winBlurPasses: adapter.winBlurPasses
    property alias winActiveOpacity: adapter.winActiveOpacity
    property alias winInactiveOpacity: adapter.winInactiveOpacity
    property alias winOpaqueApps: adapter.winOpaqueApps
    property alias theme: adapter.theme
    property alias language: adapter.language
    property alias accent: adapter.accent
    property alias mediaTint: adapter.mediaTint
    property alias trackFlash: adapter.trackFlash
    property alias pillWaveform: adapter.pillWaveform
    property alias islandLyrics: adapter.islandLyrics
    property alias lyricsTranslation: adapter.lyricsTranslation
    property alias notifWave: adapter.notifWave
    property alias clockSeconds: adapter.clockSeconds
    property alias centerMedia: adapter.centerMedia
    property alias centerShelf: adapter.centerShelf
    property alias centerTimer: adapter.centerTimer
    property alias centerNotifs: adapter.centerNotifs
    property alias centerNotifMax: adapter.centerNotifMax
    property alias centerCalendar: adapter.centerCalendar
    property alias shelfDropOpen: adapter.shelfDropOpen

    FileView {
        id: file
        path: root.home + "/.config/hypr/shell-settings.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter(); }

        JsonAdapter {
            id: adapter
            property list<string> wallpaperDirs: [root.picturesDir]
            property real glassTint: 0.38
            property string transition: "grow"
            /** "liquid" — жидкое стекло, "blur" — обычное размытие (как iOS до 26). */
            property string glassStyle: "liquid"
            /** Сила размытия в режиме "blur", px. */
            property real blurRadius: 22
            /** "full" — все эффекты всегда, "auto" — упрощать в играх, "lite" — всегда упрощённо. */
            property string effects: "auto"
            // ---- окна приложений (Hyprland): размытие под полупрозрачными окнами и прозрачность
            property bool winBlur: true
            property int winBlurSize: 8
            property int winBlurPasses: 3
            property real winActiveOpacity: 1
            property real winInactiveOpacity: 1
            /** Классы окон, которые всегда непрозрачные (игры, видео), — регулярное выражение. */
            property string winOpaqueApps: "steam_app_.*|dota2|cs2|gamescope|mpv|vlc|.*\\.exe"
            // ---- вид оболочки
            /** "dark" или "light". */
            property string theme: "dark"
            /** "auto" (по $LANG), "ru", "en" — см. Tr.qml */
            property string language: "auto"
            /** Акцентный цвет (выделение, переключатели). */
            property string accent: "#0a84ff"
            // ---- остров
            /** Плеер и эквалайзер — в цвет обложки. */
            property bool mediaTint: true
            /** Новый трек: вместо часов на 4 с — обложка и название. */
            property bool trackFlash: true
            /** Эквалайзер в свёрнутом острове. */
            property bool pillWaveform: true
            /** Строка песни из LyrX в острове. */
            property bool islandLyrics: true
            /** Показывать перевод строки (если он есть в LyrX). */
            property bool lyricsTranslation: false
            /** Волна по экрану при уведомлении. */
            property bool notifWave: true
            /** Секунды в часах. */
            property bool clockSeconds: false
            // ---- средняя панель (Super+N): какие виджеты в ней
            property bool centerMedia: true
            property bool centerShelf: true
            property bool centerTimer: true
            property bool centerNotifs: true
            /** Сколько последних уведомлений показывать. */
            property int centerNotifMax: 10
            /** Календарь раскрыт сразу. */
            property bool centerCalendar: false
            /** Файл, перетащенный на свёрнутый остров, открывает полку. */
            property bool shelfDropOpen: true
        }
    }

    // ---- окна → ~/.config/hypr/shell-generated.lua (его подключает hyprland.lua) + hyprctl reload.
    // Пишем с задержкой: пока тянут ползунок, Hyprland не перезагружается на каждый шаг.
    readonly property bool layerGlass: Quickshell.env("QS_LAYER_GLASS") === "1"
    readonly property string hyprSnippet: {
        const f = n => Number(n).toFixed(2);
        return "-- Создаётся настройками оболочки (Settings.qml). Руками не править — перезапишется.\n"
            + "hl.config({ decoration = {\n"
            + "    active_opacity = " + f(winActiveOpacity) + ",\n"
            + "    inactive_opacity = " + f(winInactiveOpacity) + ",\n"
            // Стеклу оболочки от плагина нужно включённое размытие: если окна без размытия,
            // оно остаётся включённым, а окнам его снимает правило shell-noblur.
            + "    blur = { enabled = " + (winBlur || layerGlass ? "true" : "false") + ", size = " + winBlurSize + ", passes = " + winBlurPasses + " },\n"
            + "} })\n"
            + (!winBlur && layerGlass ? "hl.window_rule({ name = \"shell-noblur\", match = { class = \".*\" }, no_blur = true })\n" : "")
            // Классическое размытие: плагин не гнёт фон у края стекла оболочки.
            // pcall — у старой сборки плагина этих ключей нет, файл не должен ломаться.
            // (Новый плагин рисует стекло по описаниям от GlassSurface — там стиль уже учтён;
            //  эти ключи нужны запасному режиму «стекло по альфе слоя».)
            // Ключи плагина — только если он загружен: иначе Hyprland пишет «unknown config key».
            + (layerGlass ? "for _, p in ipairs(hl.get_loaded_plugins()) do if p.name == \"liquid-glass\" then "
                + "hl.config({ plugin = { liquid_glass = { layer_refraction = " + (glassStyle === "blur" ? "0" : "44")
                + ", layer_dispersion = " + (glassStyle === "blur" ? "0" : "0.12") + " } } }) end end\n" : "")
            + (winOpaqueApps.trim() ? "hl.window_rule({ name = \"shell-opaque\", match = { class = \"^(" + winOpaqueApps.trim().replace(/\\/g, "\\\\").replace(/"/g, "") + ")$\" }, opaque = true })\n" : "");
    }
    property bool hyprReady: false
    onHyprSnippetChanged: if (hyprReady) hyprWrite.restart()
    Timer { interval: 1500; running: true; onTriggered: root.hyprReady = true }
    Timer {
        id: hyprWrite
        interval: 400
        onTriggered: {
            hyprFile.setText(root.hyprSnippet);
            Quickshell.execDetached(["sh", "-c", "sleep 0.2; hyprctl reload"]);
        }
    }
    FileView { id: hyprFile; path: root.home + "/.config/hypr/shell-generated.lua"; blockWrites: false }

    function addDir(d) {
        if (!d || wallpaperDirs.indexOf(d) >= 0) return;
        wallpaperDirs = wallpaperDirs.concat([d]);
    }
    function removeDir(d) { wallpaperDirs = wallpaperDirs.filter(x => x !== d); }
}
