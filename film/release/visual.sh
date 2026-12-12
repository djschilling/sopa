#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p build/{segments,edit}
py=../intro/build/venv/bin/python
segment() {
    local start=$1 stop=$2
    local movie="build/segments/$start.mp4"
    if [[ -n ${FOLLOW:-} ]]; then
        local last=$(printf 'build/cg/%04d.jpg' $((stop-1)))
        if (( start > 0 )); then
            until [[ -s "$last" ]] && grep -q "${last:t}" "build/$3.log" 2>/dev/null; do sleep 8; done
        fi
    fi
    echo "$(date +%H-%M-%S)   $3"
    "$py" titles.py $(seq "$start" $((stop-1)))
    ffmpeg -v error -y -framerate 30 -start_number "$start" -i 'build/edit/%04d.jpg' -frames:v $((stop-start)) \
        -vf 'scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p' \
        -c:v libx264 -preset fast -crf 15 -threads 10 -colorspace bt709 -color_trc bt709 -color_primaries bt709 "$movie"
    [[ $(ffprobe -v error -select_streams v -show_entries stream=nb_frames -of csv=p=0 "$movie") == $((stop-start)) ]] || exit 1
}
segment 0 150 intro
segment 540 750 daily
segment 1320 1440 end
segment 150 330 opening
segment 330 540 levels
segment 750 960 blitz
segment 960 1320 styles
for start in 0 150 330 540 750 960 1320; do
    echo "file '$start.mp4'"
done >build/segments/join.txt
ffmpeg -v error -y -f concat -i build/segments/join.txt -c copy -movflags +faststart build/picture.mp4
