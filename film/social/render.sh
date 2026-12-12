#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p build/{test,cg}
for name in "$@"; do
    echo "$(date +%H-%M-%S) $name"
    /Applications/Blender.app/Contents/MacOS/Blender -b -t 10 --python-exit-code 1 -P camera.py -- "$name" >"build/${RES:-100}-$name.log" 2>&1 || { tail -16 "build/${RES:-100}-$name.log";exit 1; }
done
