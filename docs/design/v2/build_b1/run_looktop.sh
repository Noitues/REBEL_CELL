#!/bin/bash
# B1 lookahead-2 top-up (after run_sweep2.sh): T3 starting deck and T3 veteran, seeds 7-12 (n 6 -> 12).
cd D:/rc_tmp/combat_concepts/D4_B1
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp B1_Q=looktop
for i in $(seq 1 720); do grep -q DONE log_sweep2.txt && break; sleep 10; done
V2="E_FW=shot:0,shot:4 E_FREESOAK=1"
for nd in R E N; do env E_TIER=3 timeout 1800 python fights.py s3t3 look $nd 7 13 2; env E_TIER=3 $V2 timeout 1800 python fights.py v3t3 look $nd 7 13 2; done
env E_TIER=3 $V2 timeout 1800 python fights.py v3t3 look N- 7 13 2
echo DONE
