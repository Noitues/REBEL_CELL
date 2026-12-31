#!/bin/bash
# B1 greedy veteran top-up (n -> N 60 / N- 60 / E 40 / R 40), then the novice for every B1 cell (N 30 / N- 30 / E 25 / R 25).
cd D:/rc_tmp/combat_concepts/D4_B1
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp B1_Q=gtop
V1="E_FW=shot:0 E_FREESOAK=1"; V2="E_FW=shot:0,shot:4 E_FREESOAK=1"; V3="E_FW=shot:0,shot:4,shot:2 E_FREESOAK=2"
t() { tag=$1; vars=$2; for spec in "N 31 61" "N- 31 61" "E 26 41" "R 26 41"; do set -- $spec; env $vars timeout 1800 python fights.py $tag greedy $1 $2 $(( $3 + 1 )) 2; done; }
t v3t3 "E_TIER=3 $V2"; t v4t4 "E_TIER=4 $V3"; t v2t2 "E_TIER=2 $V1"
n() { tag=$1; vars=$2; for spec in "N 30" "N- 30" "E 25" "R 25"; do set -- $spec; env $vars timeout 1800 python fights.py $tag novice $1 1 $(( $2 + 1 )) 2; done; }
n v3t3 "E_TIER=3 $V2"; n v4t4 "E_TIER=4 $V3"; n v2t2 "E_TIER=2 $V1"
n bug1t1 "E_TIER=1 E_BUG=1"; n bug2t1 "E_TIER=1 E_BUG=2"; n bug1t3 "E_TIER=3 E_BUG=1"; n bug2t3 "E_TIER=3 E_BUG=2"
echo DONE
