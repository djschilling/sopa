#!/bin/zsh
set -eu
cd "${0:A:h}"
../intro/build/venv/bin/python music.py
ffmpeg -v error -y -i build/picture.mp4 -i build/score.wav -i chapters.txt \
    -map 0:v:0 -map 1:a:0 -map_metadata 2 -map_chapters 2 \
    -metadata:s:v:0 language=eng -metadata:s:a:0 language=eng \
    -c:v copy -c:a aac -b:a 320k -movflags +faststart build/SOPA-Release-4K.mp4
ffmpeg -v error -y -i build/SOPA-Release-4K.mp4 -map 0:v:0 -map 0:a:0 -map_chapters 0 -map_metadata 0 \
    -vf scale=1920:1080:flags=lanczos -c:v libx264 -preset fast -crf 17 -threads 10 -pix_fmt yuv420p \
    -colorspace bt709 -color_trc bt709 -color_primaries bt709 -c:a copy -movflags +faststart build/SOPA-Release-HD.mp4
for tag in 4K HD; do mv -f "build/SOPA-Release-$tag.mp4" ../; done
