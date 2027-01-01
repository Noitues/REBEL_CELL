#!/bin/bash
# usage: run_tiers.sh QUEUE (S = starting deck, V = veteran); waits (capped 80 min) for the greedy/novice T1 queue to finish
cd D:/rc_tmp/combat_concepts/D4_M1/t
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp E_E12=trig2,set E_HIDE=1 E_T2EX=E,K,R
for i in $(seq 1 480); do grep -q DONE ../log_m1_gn.txt && break; sleep 10; done
V1="E_FW=shot:0 E_FREESOAK=1"; V2="E_FW=shot:0,shot:4 E_FREESOAK=1"; V3="E_FW=shot:0,shot:4,shot:2 E_FREESOAK=2"
q() { tag=$1; shift; vars=$1; shift; for spec in "N 37" "N- 37" "E 25" "R 25"; do set -- $spec; env $vars timeout 1500 python fights.py $tag greedy $1 1 $(( $2 + 1 )) 1; done; }
if [ "$1" = S ]; then
  q s2t2 "E_TIER=2"; q s3t3 "E_TIER=3"; q s4t4 "E_TIER=4"
else
  q v2t2 "E_TIER=2 $V1"; q v3t3 "E_TIER=3 $V2"; q v4t4 "E_TIER=4 $V3"
fi
echo DONE
