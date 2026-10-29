#!/bin/bash
# greedy + novice pools for the chosen rule and the Rack levers (1 process)
cd D:/rc_tmp/combat_concepts/D4_E12b
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp E_E12=trig2,set E_NODEN=0,0,10,2,3,0 E_HIDE=1
for pol in greedy novice; do
  timeout 900 python fights.py ch $pol N 1 61 1
  timeout 900 python fights.py ch $pol N- 1 61 1
  timeout 900 python fights.py ch $pol E 1 41 1
  timeout 900 python fights.py ch $pol R 1 41 1
done
for pol in greedy novice; do
  E_RACK=1,0,10,2,6,30 timeout 900 python fights.py ch_cu2 $pol R 1 41 1
  E_RACK=0,0,10,3,6,30 timeout 900 python fights.py ch_xw0 $pol R 1 41 1
  E_RACK=1,0,6,3,6,30 timeout 900 python fights.py ch_ahp6 $pol R 1 41 1
  E_T2EX=K,R timeout 900 python fights.py ch_ex $pol R 1 41 1
  E_T2EX=K,R timeout 900 python fights.py ch_ex $pol K 1 41 1
done
echo DONE
