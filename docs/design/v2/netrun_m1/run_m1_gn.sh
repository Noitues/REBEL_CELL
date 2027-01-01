#!/bin/bash
cd D:/rc_tmp/combat_concepts/D4_M1
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp E_E12=trig2,set E_NODEN=0,0,10,2,3,0 E_HIDE=1 E_T2EX=E,K,R
for pol in novice greedy; do
  for nd in N N- E R; do timeout 1800 python fights.py m1 $pol $nd 1 121 1; done
done
echo DONE
