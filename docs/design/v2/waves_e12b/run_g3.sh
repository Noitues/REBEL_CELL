#!/bin/bash
# greedy / novice pools: fix + Rack without its extra wave; runner-up (twl,set) and E11 (off) on the same footing (hidden sectors)
cd D:/rc_tmp/combat_concepts/D4_E12b
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp E_HIDE=1
E_E12=trig2,set E_NODEN=0,0,10,2,3,0 E_T2EX=E,K,R E_RACK=0,0,10,3,6,30 timeout 900 python fights.py fx_xw0 greedy R 1 41 1
for c in tw:twl,set off:off; do IFS=: read t r <<< "$c"
  for pol in greedy novice; do
    for nd in N N- E R; do E_E12=$r E_NODEN=0,0,10,2,4,0 timeout 900 python fights.py $t $pol $nd 1 41 1; done
  done
done
echo DONE
