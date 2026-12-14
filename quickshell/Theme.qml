// Общие цвета, шрифты и размеры — меняем вид всей оболочки отсюда.
pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick

Singleton {
    /** Тема оболочки: тёмная или светлая (Настройки → Оформление). */
    readonly property bool dark: Settings.theme !== "light"
    readonly property color glass:      dark ? Qt.rgba(0.11, 0.11, 0.13, 0.62) : Qt.rgba(0.96, 0.96, 0.97, 0.62)
    readonly property color glassHover: ink(0.10)
    readonly property color stroke:     ink(0.10)
    readonly property color text:       dark ? Qt.rgba(1, 1, 1, 0.92) : Qt.rgba(0, 0, 0, 0.86)
    readonly property color textDim:    dark ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(0, 0, 0, 0.5)
    readonly property color accent:     Settings.accent
    /** Тон стекла острова, панели, всплывашек. */
    readonly property color glassColor: dark ? "#1c1c1e" : "#f2f2f7"
    /** Тон стекла раскрытых панелей (остров, лаунчер). */
    readonly property color glassDeep:  dark ? Qt.rgba(0.06, 0.06, 0.07, 1) : Qt.rgba(0.97, 0.97, 0.98, 1)
    /** «Чернила» темы: белые на тёмной, чёрные на светлой — подложки, линии, дорожки. */
    function ink(a) { return dark ? Qt.rgba(1, 1, 1, a) : Qt.rgba(0, 0, 0, a * 0.85); }
    /** Матовость стекла оболочки: 0 — прозрачное, 1 — сплошной тон. */
    readonly property real glassTint: Settings.glassTint

    // ---- режим эффектов
    // Игра в фокусе — окно Steam (steam_app_*), gamescope, Dota/CS или полноэкранное окно.
    readonly property string activeClass: (ToplevelManager.activeToplevel?.appId ?? "") + ""
    readonly property bool inGame: /^(steam_app_\d+|gamescope|dota2|cs2|.*\.exe)$/i.test(activeClass)
                                 || (Hyprland.focusedWorkspace?.hasFullscreen ?? false)
    /** Полные эффекты: волна при уведомлении и снимок экрана под стеклом. Иначе — стекло над обоями. */
    readonly property bool fxFull: Settings.effects === "full" || (Settings.effects === "auto" && !inGame)



    readonly property string font:     "SF Pro Text"
    readonly property string fontIcon: "Hack Nerd Font Propo"
    readonly property int fontSize: 13

    readonly property int barHeight: 34
    readonly property int margin: 8
    readonly property int radius: 12
    readonly property int anim: 180
}
