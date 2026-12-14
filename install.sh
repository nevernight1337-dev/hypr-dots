#!/bin/sh
# Установка: раскладывает конфиги по местам, всё, что уже было, сначала копирует в резерв.
#   ./install.sh            — установить
#   ./install.sh --dry-run  — только показать, что будет сделано
# Ничего не ставит из пакетов и не трогает систему: только ~/.config и ~/.local.
set -eu
R=$(cd "$(dirname "$0")" && pwd)
C=${XDG_CONFIG_HOME:-$HOME/.config}
BIN="$HOME/.local/bin"
KIO="${XDG_DATA_HOME:-$HOME/.local/share}/kio/servicemenus"
BACKUP="${XDG_STATE_HOME:-$HOME/.local/state}/hypr-dots/backup-$(date +%Y%m%d-%H%M%S)"
DRY=0
[ "${1:-}" = "--dry-run" ] && DRY=1

say() { printf '%s\n' "$*"; }
run() { if [ $DRY = 1 ]; then say "  [dry] $*"; else "$@"; fi; }

# ---- зависимости
missing=""
need() { command -v "$1" >/dev/null 2>&1 || missing="$missing $1"; }
for c in Hyprland hyprctl qs; do need "$c"; done
if [ -n "$missing" ]; then
    say "Нет обязательного:$missing"
    say "Нужны Hyprland 0.57+ (конфиг на Lua) и Quickshell 0.3+."
    exit 1
fi
optional=""
opt() { command -v "$1" >/dev/null 2>&1 || optional="$optional $1"; }
for c in awww awww-daemon hypridle hyprlock hyprpicker grim slurp satty wl-copy wl-paste cliphist \
         playerctl curl file python3 xdg-terminal-exec dolphin zenity; do opt "$c"; done
[ -n "$optional" ] && say "Не найдено (часть функций не будет работать):$optional"

ver=$(hyprctl version 2>/dev/null | sed -n 's/^Hyprland \([0-9.]*\).*/\1/p' | head -1)
case "$ver" in
    0.5[7-9]*|0.[6-9]*|[1-9]*) ;;
    "") say "Не удалось узнать версию Hyprland (сеанс не запущен?) — продолжаю." ;;
    *) say "Hyprland $ver: нужен 0.57+ (конфиг на Lua)."; exit 1 ;;
esac

# ---- резерв
backup() {   # $1 — что сохранить
    [ -e "$1" ] || return 0
    run mkdir -p "$BACKUP$(dirname "${1#$HOME}")"
    run cp -a "$1" "$BACKUP${1#$HOME}"
}

say "Резерв: $BACKUP"
backup "$C/quickshell"
for f in hyprland.lua hypridle.conf hyprlock.conf; do backup "$C/hypr/$f"; done
for f in qs-run hypr-wall shot; do backup "$BIN/$f"; done

# ---- установка
run mkdir -p "$C/quickshell" "$C/hypr" "$C/uwsm" "$BIN" "$KIO"
run rm -rf "$C/quickshell"
run cp -a "$R/quickshell" "$C/quickshell"
for f in hyprland.lua hypridle.conf hyprlock.conf; do run cp "$R/hypr/$f" "$C/hypr/$f"; done
for f in qs-run hypr-wall shot; do run install -m 755 "$R/bin/$f" "$BIN/$f"; done
run cp "$R/kio/quickshell-shelf.desktop" "$KIO/"

# Личное — только если его ещё нет: дальше это ваши файлы.
if [ -e "$C/hypr/rules.lua" ]; then say "rules.lua уже есть — не трогаю"
else run cp "$R/hypr/rules.example.lua" "$C/hypr/rules.lua"; fi
if [ -e "$C/uwsm/env-hyprland" ]; then say "uwsm/env-hyprland уже есть — не трогаю (пример: $R/uwsm/env-hyprland)"
else run cp "$R/uwsm/env-hyprland" "$C/uwsm/env-hyprland"; fi

say ""
say "Готово. Дальше:"
say "  • свой монитор и автозапуск — в $C/hypr/rules.lua"
say "  • NVIDIA — раскомментируйте строки в $C/uwsm/env-hyprland"
say "  • стекло на уровне композитора — плагин hypr-liquid-glass (README); без него тоже работает"
say "  • перезайдите в Hyprland"
case ":$PATH:" in *":$BIN:"*) ;; *) say "  • добавьте $BIN в PATH" ;; esac
