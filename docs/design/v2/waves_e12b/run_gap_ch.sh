#!/bin/bash
cd D:/rc_tmp/combat_concepts/D4_E12b
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp E_E12=trig2,set E_NODEN=0,0,10,2,3,0 E_HIDE=1
timeout 4800 python fights.py gap_ch look3 N 1 41 2
timeout 2400 python fights.py gap_ch look N 1 41 2
timeout 600 python fights.py gap_ch greedy N 1 41 2
echo DONE
