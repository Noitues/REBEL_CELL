#!/bin/bash
cd D:/rc_tmp/combat_concepts/D4_B1
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp
( timeout 900 python sim.py --selftest ) > selftest_e11.txt 2>&1
for v in "" "E_FW=shot:0,shot:4,shot:2" "E_FW=block:1,block:3,block:5" "E_FREESOAK=2" "E_BUG=2" "E_TIER=3 E_FW=shot:0,shot:4,shot:2 E_FREESOAK=2" "E_TIER=3 E_BUG=2" "E_TIER=4 E_FW=shot:0,block:1,shot:4 E_FREESOAK=1 E_BUG=1"; do
  env $v timeout 900 python tools/selftest_b1.py
done > selftest_b1.txt 2>&1
echo DONE >> selftest_b1.txt
