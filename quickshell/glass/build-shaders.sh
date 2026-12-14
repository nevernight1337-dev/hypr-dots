#!/bin/sh
# Компилирует шейдеры стекла в .qsb (формат Qt RHI). Запускать после правки shaders/*.frag.
set -e
cd "$(dirname "$0")/shaders"
for f in *.frag; do
    /usr/lib/qt6/bin/qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o "$f.qsb" "$f"
    echo "собран $f.qsb"
done
