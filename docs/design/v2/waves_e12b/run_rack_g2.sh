#!/bin/bash
# greedy pools: Elite levers (the Elite and layer-4 Rack cost greedy 27 % under trig2, E11 17 %)
cd D:/rc_tmp/combat_concepts/D4_E12b
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp E_E12=trig2,set E_NODEN=0,0,10,2,3,0 E_HIDE=1
E_ELITE=0,0,10,2,6,30 timeout 900 python fights.py ch_ecu2 greedy E 1 41 1
E_T2EX=E,K,R timeout 900 python fights.py ch_exall greedy E 1 41 1
E_ELITE=0,0,10,2,5,30 timeout 900 python fights.py ch_ecu2w5 greedy E 1 41 1
E_RACK=1,0,10,2,5,30 timeout 900 python fights.py ch_rcu2w5 greedy R 1 41 1
E_ELITE=0,0,6,3,6,30 timeout 900 python fights.py ch_eahp6 greedy E 1 41 1
echo DONE
