#!/bin/bash
# usage: lod_lab.sh <out dir> <log name> [lod_lab args...]  (one capture batch under the GPU lock; windowed through run_windowed.py)
cd D:/rc_art/godot_look_lod
OUT=$1; NAME=$2; shift 2
mkdir -p "$OUT"
python tools/look_parity/lod_gpu_lock.py "godot lod_lab $NAME" -- python tools/run_windowed.py --log "$OUT/log_$NAME.log" --timeout 1500 -- --resolution 1920x1080 res://tools/look_parity/lod_lab.tscn -- --out="$OUT" "$@" < /dev/null
