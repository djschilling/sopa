#!/bin/zsh
set -eu
cd "${0:A:h}"
py=../intro/build/venv/bin/python
mkdir -p build/{test,cg} ../SOPA-Social/Covers
/Applications/Blender.app/Contents/MacOS/Blender -b -t 6 --python-exit-code 1 -P logo.py
./render.sh opening levels daily end styles blitz
"$py" sound.py
"$py" covers.py
for shot in story square origin reel feed; do
    "$py" edit.py "$shot"
    "$py" encode.py "$shot"
done
"$py" check.py
"$py" package.py
