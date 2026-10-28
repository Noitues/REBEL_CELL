#!/bin/bash
# usage: iterate.sh <iter name> [capture args...]  -> capture (GPU lock) + compare against the city-only target and plate 01; sheet in $G1/sheets
G1=/d/rc_scratch/g1
N=$1; shift
bash /d/rc_art/godot_look_tide/tools/look_parity/run_capture.sh $G1/runs $N "$@"
tail -3 $G1/runs/log_$N.log
grep -i "error\|SHADER" $G1/runs/log_$N.log | head -10
python /d/rc_art/godot_look_tide/tools/look_parity/parity_compare.py --godot $G1/runs/$N.png --target $G1/target_city.png --plate /d/rc_art/art-pass/docs/concepts/tide_raid/P3_plates/plates/01_plan.png --out $G1/sheets --name $N
