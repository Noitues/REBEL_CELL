#!/bin/bash
# lookahead-2 pools for the fix (trig2 exemption at Elite and both Racks); N = gap_ch look N (same rule at Routers)
cd D:/rc_tmp/combat_concepts/D4_E12b
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp E_E12=trig2,set E_NODEN=0,0,10,2,3,0 E_HIDE=1 E_T2EX=E,K,R
timeout 3000 python fights.py fx look R 1 31 2
timeout 3000 python fights.py fx look E 1 31 2
timeout 3000 python fights.py fx look N- 1 31 2
echo DONE
