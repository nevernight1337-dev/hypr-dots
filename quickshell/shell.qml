//@ pragma UseQApplication
// Своя оболочка для Hyprland на Quickshell (QML).
// Перезагружается сама при сохранении файлов. Запуск вручную: qs
import Quickshell
import QtQuick
import "glass"

ShellRoot {
    // Панель на каждом мониторе
    Variants {
        model: Quickshell.screens
        Bar {}
    }
    // Всплывашка раскладки и громкости
    // Стиль всего стекла (жидкое / размытие) — из настроек в библиотеку glass.
    Binding { target: GlassStyle; property: "classicTarget"; value: Settings.glassStyle === "blur" ? 1 : 0 }
    Binding { target: GlassStyle; property: "classicBlur"; value: Settings.blurRadius }
    Binding { target: GlassStyle; property: "dark"; value: Theme.dark }
    Binding { target: GlassStyle; property: "accent"; value: Theme.accent }
    Osd {}
    // Часы-остров: уведомления, календарь
    // Волна по экрану при уведомлении
    Gather { id: gather }
    LiveIsland { gatherFx: gather }
    // Приложение настроек (qs ipc call settings open)
    SettingsApp {}
    // Лаунчер программ (Alt+Space)
    Launcher {}
    // Синглтоны создаются при первом обращении — LyrX нужен сразу (опрос файлов, IPC).
    Component.onCompleted: void LyrxStore.connected
    // Меню выхода (Super+Escape, кнопка ⏻); волна Sweep — внутри него
    PowerMenu {}
}
