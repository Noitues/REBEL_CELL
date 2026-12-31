#!/bin/bash
# B1 build-size sweep, greedy (runs after run_greedy.sh), smaller pools: N 20, N- 20, E 15, R 15.
cd D:/rc_tmp/combat_concepts/D4_B1
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp B1_Q=sweep
for i in $(seq 1 720); do grep -q DONE log_greedy.txt && break; sleep 10; done
q() { tag=$1; shift; vars=$1; shift; for spec in "N 20" "N- 20" "E 15" "R 15"; do set -- $spec; env $vars timeout 3000 python fights.py $tag greedy $1 1 $(( $2 + 1 )) 2; done; }
q c1t4 "E_TIER=4 E_FW=shot:0"
q d1t3 "E_TIER=3 E_FREESOAK=1"
q c1t3 "E_TIER=3 E_FW=shot:0"
q k3t3 "E_TIER=3 E_FW=block:1,block:3 E_FREESOAK=1"
q k4t4 "E_TIER=4 E_FW=block:1,block:3,block:5 E_FREESOAK=2"
echo DONE
