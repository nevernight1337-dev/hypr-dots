#!/bin/sh
# Полка: сохранить картинку, брошенную из браузера (http(s) или data:…;base64), и напечатать путь.
#   shelf-fetch.sh <адрес> <папка>
url=$1; dir=$2
mkdir -p "$dir" || exit 1
tmp=$(mktemp "$dir/.dl.XXXXXX") || exit 1
trap 'rm -f "$tmp"' EXIT
name=""
case "$url" in
    data:*\;base64,*) printf '%s' "${url#*,}" | base64 -d > "$tmp" 2>/dev/null || exit 1 ;;
    http://*|https://*)
        curl -fsSL --max-time 40 --max-filesize 209715200 -A "Mozilla/5.0 (X11; Linux x86_64)" -o "$tmp" "$url" || exit 1
        name=$(python3 -c 'import sys,urllib.parse as u; p=u.urlsplit(sys.argv[1]).path; print(u.unquote(p.rsplit("/",1)[-1]))' "$url") ;;
    *) exit 1 ;;
esac
[ -s "$tmp" ] || exit 1
mime=$(file -b --mime-type "$tmp")
case $mime in
    image/png) ext=png ;; image/jpeg) ext=jpg ;; image/gif) ext=gif ;; image/webp) ext=webp ;;
    image/avif) ext=avif ;; image/svg+xml) ext=svg ;; image/bmp) ext=bmp ;;
    video/mp4) ext=mp4 ;; video/webm) ext=webm ;;
    *) exit 2 ;;   # не картинка (страница, ошибка) — пусть будет ссылкой
esac
name=$(printf '%s' "$name" | tr -d '/\\:*?"<>|' | cut -c1-80)
base=${name%.*}
[ -n "$base" ] || base="картинка-$(date +%H%M%S)"
out="$dir/$base.$ext"; i=1
while [ -e "$out" ]; do out="$dir/$base-$i.$ext"; i=$((i + 1)); done
mv "$tmp" "$out" && trap - EXIT && printf '%s\n' "$out"
