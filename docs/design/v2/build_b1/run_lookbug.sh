#!/bin/bash
# B1 lookahead-2 Bug queue (2 procs), n 6 per node.
cd D:/rc_tmp/combat_concepts/D4_B1
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp B1_Q=lookbug
q() { tag=$1; shift; vars=$1; shift; for nd in "$@"; do env $vars timeout 3000 python fights.py $tag look $nd 1 7 2; done; }
q bug1t1 "E_TIER=1 E_BUG=1" N- N E R
q bug2t3 "E_TIER=3 E_BUG=2" N- N E R
q bug1t3 "E_TIER=3 E_BUG=1" N- N E R
echo DONE
