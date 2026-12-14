#!/bin/sh
# Обновить репозиторий из живых конфигов (~/.config/…, ~/.local/bin/…).
# Личное сюда не попадает: настройки оболочки (shell-settings.json), сгенерированные
# правила окон, rules.lua (мониторы, свой автозапуск). env-hyprland в репозитории свой
# (NVIDIA закомментирована) — его правьте здесь, в uwsm/env-hyprland.
set -eu
R=$(cd "$(dirname "$0")/.." && pwd)
C=${XDG_CONFIG_HOME:-$HOME/.config}

rsync -a --delete \
    --exclude '.qmlls.ini' --exclude '*.qmlc' --exclude '.cache/' \
    "$C/quickshell/" "$R/quickshell/"

mkdir -p "$R/hypr" "$R/bin" "$R/kio"
for f in hyprland.lua hypridle.conf hyprlock.conf; do cp "$C/hypr/$f" "$R/hypr/$f"; done
for f in qs-run hypr-wall shot; do cp "$HOME/.local/bin/$f" "$R/bin/$f"; done
cp "$HOME/.local/share/kio/servicemenus/quickshell-shelf.desktop" "$R/kio/"

# Проверка на личное: имя пользователя, домашняя папка, адреса.
# Публичный ник (git user.name) содержит имя пользователя — его строки не считаем утечкой.
nick=$(git -C "$R" config user.name || true)
if grep -rnIE "$(id -un)|/run/media|$HOME" "$R" --exclude-dir=.git --exclude=sync.sh \
    | { if [ -n "$nick" ]; then grep -vF "$nick"; else cat; fi; } | grep .; then
    echo "!!! выше — личные данные, уберите перед коммитом" >&2
    exit 1
fi
echo "готово: $R"
