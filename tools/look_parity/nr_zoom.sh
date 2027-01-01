#!/bin/bash
# usage: nr_zoom.sh <out dir> <log name> [nr_zoom args...]  (one capture batch under the GPU lock; windowed through run_windowed.py)
cd D:/rc_art/godot_look_tide
OUT=$1; NAME=$2; shift 2
mkdir -p "$OUT"
python tools/look_parity/nr_gpu_lock.py "godot nr_zoom $NAME" -- python tools/run_windowed.py --log "$OUT/log_$NAME.log" --timeout 1200 -- --resolution 1920x1080 res://tools/look_parity/nr_zoom.tscn -- --out="$OUT" "$@" < /dev/null
