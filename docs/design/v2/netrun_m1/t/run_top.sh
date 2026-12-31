#!/bin/bash
# usage: run_top.sh WAITLOG CFG... ; greedy tier pools topped up to N 81 / N- 81 / E 51 / R 51 (same seeds 1.. as the first pools)
cd D:/rc_tmp/combat_concepts/D4_M1/t
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp E_E12=trig2,set E_HIDE=1 E_T2EX=E,K,R
W=$1; shift
for i in $(seq 1 540); do grep -q DONE $W && break; sleep 10; done
V1="E_FW=shot:0 E_FREESOAK=1"; V2="E_FW=shot:0,shot:4 E_FREESOAK=1"; V3="E_FW=shot:0,shot:4,shot:2 E_FREESOAK=2"
for cfg in "$@"; do
  case $cfg in
    s2) tag=s2t2; vars="E_TIER=2";; s3) tag=s3t3; vars="E_TIER=3";; s4) tag=s4t4; vars="E_TIER=4";;
    v2) tag=v2t2; vars="E_TIER=2 $V1";; v3) tag=v3t3; vars="E_TIER=3 $V2";; v4) tag=v4t4; vars="E_TIER=4 $V3";;
  esac
  env $vars timeout 1500 python fights.py $tag greedy N 38 82 1; env $vars timeout 1500 python fights.py $tag greedy N- 38 82 1
  env $vars timeout 1500 python fights.py $tag greedy E 26 52 1; env $vars timeout 1500 python fights.py $tag greedy R 26 52 1
done
echo DONE
