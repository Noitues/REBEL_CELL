#!/bin/bash
# Films a lab scene off screen: render.sh <out.avi> <fps> <res://scene.tscn> [-- args]. R=1920x1080 for the full picture. Prints script and shader errors. Needs tools/cloud/setup.sh first. One at a time per machine.
O=$1; F=$2; shift 2; cd "$(dirname "$0")/../.." || exit 1; mkdir -p "$(dirname "$O")"
xvfb-run -a -s "-screen 0 1920x1080x24" python3 tools/run_windowed.py --allow-main-checkout --timeout "${T:-600}" --log "$O.log" -- --resolution "${R:-1280x720}" --fixed-fps "$F" --write-movie "$O" "$@" 2>&1 | tail -1
grep -i "script error\|shader error" -A2 "$O.log" | head -20
