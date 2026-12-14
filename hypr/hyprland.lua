-- Hyprland — второй сеанс рядом с KDE.
-- Приложения и тема общие с KDE, а клавиши, автозапуск и программы по умолчанию свои.
-- Запускается через uwsm: пункт «Hyprland (uwsm-managed)» в SDDM.
-- Переменные окружения (NVIDIA, Qt) — в ~/.config/uwsm/env-hyprland.
-- Своё (мониторы, личный автозапуск) — в ~/.config/hypr/rules.lua: он читается в конце.
-- Справка по API: /usr/share/hypr/stubs/hl.meta.lua, https://wiki.hypr.land/configuring/

---------------------------------------------------------------- окружение
-- Переменные берём из ~/.config/uwsm/env-hyprland: при входе через uwsm их
-- выставляет он, а при обычном входе («Hyprland») — этот блок. Один источник.
do
    local f = io.open(os.getenv("HOME") .. "/.config/uwsm/env-hyprland")
    if f then
        local vars = {}
        for line in f:lines() do
            local k, v = line:match("^%s*export%s+([%w_]+)=(.*)$")
            if k then
                v = v:gsub('^"(.*)"$', "%1")
                v = v:gsub("%$([%w_]+)", function(n) return vars[n] or os.getenv(n) or "" end)
                vars[k] = v
                hl.env(k, v)
            end
        end
        f:close()
    end
end

---------------------------------------------------------------- программы
local terminal = "xdg-terminal-exec"      -- → ghostty (~/.config/hyprland-xdg-terminals.list)
local files    = "dolphin"
local browser  = "firefox"
local launcher = "qs ipc call launcher toggle"   -- свой лаунчер на жидком стекле (Launcher.qml)

---------------------------------------------------------------- монитор
-- Любой монитор — в родном режиме. Свой (частота, масштаб) задайте в rules.lua:
--   hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@120", position = "0x0", scale = 1 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

---------------------------------------------------------------- автозапуск
hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl setcursor breeze_cursors 24")  -- курсор как в KDE
    hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/qs-run")   -- своя оболочка (Quickshell), с автоперезапуском
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("hypr-wall --restore")              -- обои (см. ~/.local/bin/hypr-wall)
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("wl-paste --type text  --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)

---------------------------------------------------------------- вид и ввод
hl.config({
    input = {
        kb_layout  = "us,ru",
        kb_options = "grp:alt_shift_toggle",   -- как в KDE: Alt+Shift
        follow_mouse = 1,
        accel_profile = "flat",
        sensitivity = 0,
    },

    general = {
        gaps_in  = 5,
        gaps_out = 10,
        border_size = 2,
        col = {
            active_border   = "rgba(ffffff55)",
            inactive_border = "rgba(ffffff14)",
        },
        layout = "dwindle",
        resize_on_border = true,
    },

    decoration = {
        rounding = 14,
        rounding_power = 2,
        shadow = {
            enabled = true,
            range = 24,
            render_power = 3,
            color = "rgba(00000066)",
        },
        blur = {
            enabled = true,
            size = 8,
            passes = 3,
            vibrancy = 0.2,
            popups = true,
        },
    },

    animations = { enabled = true },

    dwindle = { preserve_split = true },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        vrr = 0,
    },

    cursor = {
        no_hardware_cursors = true,   -- NVIDIA: без этого курсор иногда мерцает
    },
})

-- Анимации: пружины для окон, мягкие кривые для остального
hl.curve("smooth", { type = "bezier", points = { {0.25, 1}, {0.5, 1} } })
hl.curve("linear", { type = "bezier", points = { {0, 0},    {1, 1}   } })
hl.curve("spring", { type = "spring", mass = 1, stiffness = 260, damping = 24 })

hl.animation({ leaf = "global",     enabled = true, speed = 10,  bezier = "default" })
hl.animation({ leaf = "windows",    enabled = true, speed = 5,   spring = "spring" })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 4,   spring = "spring", style = "popin 85%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2,   bezier = "linear", style = "popin 85%" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3,   bezier = "smooth" })
hl.animation({ leaf = "border",     enabled = true, speed = 5,   bezier = "smooth" })
hl.animation({ leaf = "layers",     enabled = true, speed = 3.5, bezier = "smooth", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4,   bezier = "smooth", style = "slide" })

-- Полупрозрачные слои оболочки размываем
-- Оболочка рисует жидкое стекло сама: без блюра Hyprland и без его анимаций слоёв.
-- Эффекты оболочки, которые сами снимают экран, не должны попадать в свой же захват.
-- (правило no_screen_share для quickshell-fx убрано: живое стекло захватывает окна, а не экран,
--  поэтому остров и всплывашки теперь попадают на скриншоты и в стримы, как в KDE)
-- namespace сравнивается со всей строкой (RE2::FullMatch), поэтому ".*" в конце обязателен.
hl.layer_rule({ name = "shell", match = { namespace = "quickshell.*" }, blur = false, no_anim = true })
-- Стекло оболочки под этими слоями рисует плагин liquid-glass (форма — по альфе слоя);
-- без blur = true Hyprland не зовёт размытие, и плагину нечего заменять.
hl.layer_rule({ name = "shell-glass", match = { namespace = "quickshell-glass.*" }, blur = true })

-- Не даём приложениям разворачиваться самим: раскладкой управляет Hyprland
-- Настройки оболочки (окно Quickshell; заголовок зависит от языка) — плавающее, по центру
hl.window_rule({ name = "shell-settings", match = { title = "^(Настройки Hyprland|Hyprland Settings)$" }, float = true, center = true, size = "1000 660" })
hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

-- Чинит перетаскивание у XWayland-окон без заголовка
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

---------------------------------------------------------------- клавиши
local mod = "SUPER"
local function key(k) return mod .. " + " .. k end

-- Программы
hl.bind(key("W"),          hl.dsp.exec_cmd(terminal))
hl.bind(key("Return"),     hl.dsp.exec_cmd(terminal))
hl.bind(key("E"),          hl.dsp.exec_cmd(files))
hl.bind(key("B"),          hl.dsp.exec_cmd(browser))
hl.bind("ALT + Space",     hl.dsp.exec_cmd(launcher))
hl.bind("CTRL + SHIFT + Space", hl.dsp.exec_cmd(launcher))     -- как Spotlight в KDE
-- Календарь и уведомления (живой остров)
hl.bind(key("N"), hl.dsp.exec_cmd("qs ipc call island toggle"))
hl.bind(key("SHIFT + V"),  hl.dsp.exec_cmd("cliphist list | fuzzel --dmenu | cliphist decode | wl-copy"))

-- Окна
hl.bind(key("Q"),          hl.dsp.window.close())
hl.bind("ALT + F4",        hl.dsp.window.close())
hl.bind(key("F"),          hl.dsp.window.fullscreen())
hl.bind(key("M"),          hl.dsp.window.fullscreen({ mode = "maximized" }))  -- развернуть с отступами
hl.bind(key("V"),          hl.dsp.window.float({ action = "toggle" }))
hl.bind(key("J"),          hl.dsp.layout("togglesplit"))
hl.bind(key("P"),          hl.dsp.window.pseudo())
hl.bind("ALT + Tab",       hl.dsp.window.cycle_next())

for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(key(dir),              hl.dsp.focus({ direction = dir }))
    hl.bind(key("SHIFT + " .. dir), hl.dsp.window.move({ direction = dir }))
end

hl.bind(key("mouse:272"), hl.dsp.window.drag(),   { mouse = true })
hl.bind(key("mouse:273"), hl.dsp.window.resize(), { mouse = true })

-- Рабочие столы: Super+цифра, и как в KDE — Ctrl+F1…F4
for i = 1, 9 do
    hl.bind(key(i),              hl.dsp.focus({ workspace = i }))
    hl.bind(key("SHIFT + " .. i), hl.dsp.window.move({ workspace = i }))
end
for i = 1, 4 do
    hl.bind("CTRL + F" .. i, hl.dsp.focus({ workspace = i }))
end
-- Перенести окно на соседний стол (как в KDE: Super+Ctrl+Shift+стрелки) и Ctrl+Shift+F1…F4
hl.bind(key("CTRL + SHIFT + left"),  hl.dsp.window.move({ workspace = "r-1" }))
hl.bind(key("CTRL + SHIFT + right"), hl.dsp.window.move({ workspace = "r+1" }))
for i = 1, 4 do
    hl.bind("CTRL + SHIFT + F" .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(key("CTRL + left"),  hl.dsp.focus({ workspace = "e-1" }))
hl.bind(key("CTRL + right"), hl.dsp.focus({ workspace = "e+1" }))
hl.bind(key("mouse_down"),   hl.dsp.focus({ workspace = "e+1" }))
hl.bind(key("mouse_up"),     hl.dsp.focus({ workspace = "e-1" }))
hl.bind(key("S"),            hl.dsp.workspace.toggle_special("scratch"))
hl.bind(key("ALT + S"),      hl.dsp.window.move({ workspace = "special:scratch" }))   -- убрать окно в блокнот
hl.bind(key("D"),            hl.dsp.exec_cmd("qs ipc call shelf stashWindow"))   -- окно на полку (вернуть — щелчком на полке)

-- Скриншоты: область → редактор satty; Shift — весь экран
-- Снимки экрана (~/.local/bin/shot): экран замирает в момент нажатия, как в KDE.
hl.bind(key("SHIFT + S"), hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/shot"))          -- область → сразу в буфер
hl.bind("Print",          hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/shot edit"))     -- область → редактор
hl.bind("SHIFT + Print",  hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/shot screen"))   -- весь экран → редактор
hl.bind(key("I"),         hl.dsp.exec_cmd("qs ipc call settings toggle"))   -- настройки оболочки
hl.bind(key("SHIFT + C"), hl.dsp.exec_cmd("hyprpicker -a"))   -- пипетка: цвет в буфер

-- Сеанс
hl.bind(key("L"),            hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(key("Escape"),       hl.dsp.exec_cmd("qs ipc call power toggle"))   -- меню выхода
hl.bind("CTRL + ALT + Delete", hl.dsp.exit())   -- выйти из сеанса

-- Звук и медиа (работают и на заблокированном экране)
local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), held)
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      held)
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })
hl.bind("XF86AudioPlay",        hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause",       hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",        hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",        hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- Свои дополнения — отдельным файлом (~/.config/hypr/rules.lua), если он есть
pcall(require, "rules")

---------------------------------------------------------------- жидкое стекло под окнами
-- Свой плагин (~/src/hypr-liquid-glass, README там же). После обновления Hyprland — пересобрать:
-- cd ~/src/hypr-liquid-glass && make clean && make. Если Hyprland падает при входе —
-- закомментировать строку ниже из TTY (Ctrl+Alt+F3) или из сеанса KDE.
-- Нет плагина — оболочка рисует стекло сама (по снимку экрана), всё остальное работает.
local glass_so = os.getenv("HOME") .. "/src/hypr-liquid-glass/liquid-glass.so"
local glass_f = io.open(glass_so)
if glass_f then glass_f:close(); hl.plugin.load(glass_so) end
local function plugin_loaded(name)
    for _, p in ipairs(hl.get_loaded_plugins()) do
        if p.name == name then return true end
    end
    return false
end
if plugin_loaded("liquid-glass") then
    hl.config({ plugin = { liquid_glass = { refraction = 32, edge_clarity = 0.6 } } })
end

-- Окна (прозрачность, размытие) из настроек оболочки — файл пишет Settings.qml
pcall(dofile, os.getenv("HOME") .. "/.config/hypr/shell-generated.lua")
