#!/bin/bash
cd D:/rc_tmp/combat_concepts/D4_M1
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp E_E12=trig2,set E_NODEN=0,0,10,2,3,0 E_HIDE=1 E_T2EX=E,K,R
timeout 3600 python fights.py fx look R 22 47 2
timeout 1500 python fights.py fx look E 31 51 2
timeout 900 python fights.py fx look N- 31 81 2
echo DONE
