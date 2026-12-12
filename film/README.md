# SOPA release film

![Five social cuts with their respective dimensions and durations](overview.jpg)

The [48-second release film](release/README.md) and [five social cuts](social/README.md) share the game's levels, solution hints and typefaces. The portrait shots use their own camera framing. Post copy is available in [English](SOPA-Social/Post-copy-EN.txt) and [German](SOPA-Social/Posting-Texte-DE.txt).

## Render on macOS

Use Blender 5.2 with Metal, Python 3, FFmpeg with libx264 and FFprobe. From this directory, run the two commands in order. The first sets up the Python environment and generates the frames and soundtrack used by the second.

```sh
./release/make.sh
./social/make.sh
```

The scripts check the videos after encoding. The 4K and HD files appear here, alongside `SOPA-Social.zip`. The uncompressed package contents are in `SOPA-Social/`. Rendering requires several GB of temporary space. All exports and frame caches stay local.
