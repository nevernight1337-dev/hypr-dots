-- Свои дополнения к hyprland.lua. install.sh кладёт этот файл как ~/.config/hypr/rules.lua,
-- если такого ещё нет; дальше он ваш — обновления его не трогают.

-- Монитор (узнать имя: hyprctl monitors):
-- hl.monitor({ output = "DP-1", mode = "2560x1440@165", position = "0x0", scale = 1 })

-- Свой автозапуск:
-- hl.on("hyprland.start", function()
--     hl.exec_cmd("telegram-desktop -startintray")
-- end)

-- Свои клавиши:
-- hl.bind("SUPER + T", hl.dsp.exec_cmd("telegram-desktop"))
