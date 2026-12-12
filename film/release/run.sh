#!/bin/zsh
set -eu
cd "${0:A:h}"
/Applications/Blender.app/Contents/MacOS/Blender -b -t 10 --python-exit-code 1 -P "$1.py"
