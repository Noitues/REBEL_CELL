#!/bin/bash
# chosen rule: seeds 41-70 to bring the paired se under 1.2 (n 40 gave se 1.6)
cd D:/rc_tmp/combat_concepts/D4_E12b
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp E_E12=trig2,set E_NODEN=0,0,10,2,3,0 E_HIDE=1
timeout 3000 python fights.py gap_ch look3 N 41 71 3
timeout 1500 python fights.py gap_ch look N 41 71 3
timeout 600 python fights.py gap_ch greedy N 41 71 3
echo DONE
