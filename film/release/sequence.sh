#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p build/{qa,cg}
for shot in "$@"; do
    echo "$(date +%H-%M-%S)   $shot"
    ./run.sh "$shot" > "build/$shot.log" 2>&1 || { tail -20 "build/$shot.log"; exit 1; }
    tail -4 "build/$shot.log"
done
