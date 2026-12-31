#!/bin/bash
# B1 lookahead-2 queue (2 procs), n 6 per node (CPU shared with E12b).
cd D:/rc_tmp/combat_concepts/D4_B1
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp B1_Q=look
V1="E_FW=shot:0 E_FREESOAK=1"; V2="E_FW=shot:0,shot:4 E_FREESOAK=1"; V3="E_FW=shot:0,shot:4,shot:2 E_FREESOAK=2"
q() { tag=$1; shift; vars=$1; shift; for nd in "$@"; do env $vars timeout 3000 python fights.py $tag look $nd 1 7 2; done; }
q s3t3 "E_TIER=3" N E R
q v3t3 "E_TIER=3 $V2" N- N E R
q bug2t1 "E_TIER=1 E_BUG=2" N- N E R
q s2t2 "E_TIER=2" N
q v2t2 "E_TIER=2 $V1" N- N E R
q s4t4 "E_TIER=4" N E R
q v4t4 "E_TIER=4 $V3" N- N E R
echo DONE
