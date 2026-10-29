#!/bin/bash
# usage: run_look_t.sh WAITLOG CFG... ; lookahead-2 normal-fight pools (N-, N; 12 seeds) per tier config; waits (capped 30 min) for WAITLOG to hold DONE
cd D:/rc_tmp/combat_concepts/D4_M1/t
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp E_E12=trig2,set E_HIDE=1 E_T2EX=E,K,R
W=$1; shift
if [ "$W" != "-" ]; then for i in $(seq 1 180); do grep -q DONE $W && break; sleep 10; done; fi
V1="E_FW=shot:0 E_FREESOAK=1"; V2="E_FW=shot:0,shot:4 E_FREESOAK=1"; V3="E_FW=shot:0,shot:4,shot:2 E_FREESOAK=2"
for cfg in "$@"; do
  case $cfg in
    s2) tag=ls2t2; vars="E_TIER=2";; s3) tag=ls3t3; vars="E_TIER=3";; s4) tag=ls4t4; vars="E_TIER=4";;
    v2) tag=lv2t2; vars="E_TIER=2 $V1";; v3) tag=lv3t3; vars="E_TIER=3 $V2";; v4) tag=lv4t4; vars="E_TIER=4 $V3";;
  esac
  for nd in N- N; do env $vars timeout 3000 python fights.py $tag look $nd 1 13 1; done
done
echo DONE
