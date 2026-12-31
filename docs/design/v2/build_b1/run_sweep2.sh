#!/bin/bash
# B1 build-size sweep 2 (greedy; after run_bugtop.sh): the smallest build that closes each step.
cd D:/rc_tmp/combat_concepts/D4_B1
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp B1_Q=sweep2
for i in $(seq 1 720); do grep -q DONE log_bugtop.txt && break; sleep 10; done
q() { tag=$1; shift; vars=$1; shift; for spec in "N 20" "N- 20" "E 15" "R 15"; do set -- $spec; env $vars timeout 3000 python fights.py $tag greedy $1 1 $(( $2 + 1 )) 2; done; }
q c2t4 "E_TIER=4 E_FW=shot:0,shot:4"
q c2d1t2 "E_TIER=2 E_FW=shot:0,shot:4 E_FREESOAK=1"
echo DONE
