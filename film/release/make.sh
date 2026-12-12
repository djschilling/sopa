#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p build/{blitz,old,new,final,cg,edit}
py=../intro/build/venv/bin/python
if [[ ! -x "$py" ]]; then
    python3 -m venv ../intro/build/venv
    "$py" -m pip install -r ../intro/requirements.txt
fi
if [[ ! -s ../intro/build/sopa.wav ]]; then
    (cd ../intro && build/venv/bin/python sound.py)
fi
"$py" motion.py
"$py" texture.py
ffmpeg -v error -y -i assets/Blitz.mp4 -q:v 1 -start_number 0 build/blitz/%03d.jpg
"$py" neon.py
./run.sh shot
"$py" composite.py
./sequence.sh daily end opening levels blitz styles
./visual.sh
./mix.sh
"$py" check.py
