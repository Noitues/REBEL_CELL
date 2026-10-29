#!/bin/bash
# B1 Bug pools top-up (greedy; runs after run_sweep.sh): the Bug reshuffles every draw, so pairing is lost and n 25-30 is inside the noise.
cd D:/rc_tmp/combat_concepts/D4_B1
export TEMP=D:/rc_tmp/tmp TMP=D:/rc_tmp/tmp B1_Q=bugtop
for i in $(seq 1 720); do grep -q DONE log_sweep.txt && break; sleep 10; done
for b in 1 2; do
  env E_TIER=1 E_BUG=$b timeout 3000 python fights.py bug${b}t1 greedy N- 31 101 2
  env E_TIER=1 E_BUG=$b timeout 3000 python fights.py bug${b}t1 greedy N 31 101 2
  env E_TIER=1 E_BUG=$b timeout 3000 python fights.py bug${b}t1 greedy E 26 41 2
  env E_TIER=1 E_BUG=$b timeout 3000 python fights.py bug${b}t1 greedy R 26 41 2
done
for b in 2 1; do
  env E_TIER=3 E_BUG=$b timeout 3000 python fights.py bug${b}t3 greedy N- 31 81 2
  env E_TIER=3 E_BUG=$b timeout 3000 python fights.py bug${b}t3 greedy N 31 61 2
done
echo DONE
