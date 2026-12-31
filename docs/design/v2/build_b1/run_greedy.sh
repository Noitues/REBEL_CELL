#!/bin/bash
# B1 greedy queue (2 procs). Builds: V1 = T2 typical veteran, V2 = T3, V3 = T4 (README).
cd D:/rc_tmp/combat_concepts/D4_B1
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp B1_Q=greedy
V1="E_FW=shot:0 E_FREESOAK=1"; V2="E_FW=shot:0,shot:4 E_FREESOAK=1"; V3="E_FW=shot:0,shot:4,shot:2 E_FREESOAK=2"
q() { tag=$1; shift; vars=$1; shift; for spec in "N 30" "N- 30" "E 25" "R 25"; do set -- $spec; env $vars timeout 3000 python fights.py $tag greedy $1 1 $(( $2 + 1 )) 2; done; }
q v3t3 "E_TIER=3 $V2"
q v4t4 "E_TIER=4 $V3"
q v2t2 "E_TIER=2 $V1"
q bug1t1 "E_TIER=1 E_BUG=1"
q bug2t1 "E_TIER=1 E_BUG=2"
q bug2t3 "E_TIER=3 E_BUG=2"
q bug1t3 "E_TIER=3 E_BUG=1"
echo DONE
