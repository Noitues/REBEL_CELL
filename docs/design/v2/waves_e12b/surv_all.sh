#!/bin/bash
cd D:/rc_tmp/combat_concepts/D4_E12b
FX='{"look": {"N": "gap_ch", "N-": "fx", "E": "fx", "K": "fx:E", "R": "fx"}, "greedy": {"N": "ch", "N-": "ch", "E": "ch_exall", "K": "ch_exall:E", "R": "ch_ex"}, "novice": {"N": "ch", "N-": "ch", "E": "ch_ex:K", "K": "ch_ex", "R": "ch_ex"}}'
CH='{"greedy": {"N": "ch", "N-": "ch", "E": "ch", "K": "ch:E", "R": "ch"}, "novice": {"N": "ch", "N-": "ch", "E": "ch", "K": "ch:E", "R": "ch"}}'
TW='{"greedy": {"N": "tw", "N-": "tw", "E": "tw", "K": "tw:E", "R": "tw"}, "novice": {"N": "tw", "N-": "tw", "E": "tw", "K": "tw:E", "R": "tw"}}'
OFF='{"greedy": {"N": "off", "N-": "off", "E": "off", "K": "off:E", "R": "off"}, "novice": {"N": "off", "N-": "off", "E": "off", "K": "off:E", "R": "off"}}'
for V in "$FX" "$CH" "$TW" "$OFF"; do for r in 30 40; do timeout 900 python report_b.py "$V" 1000 $r > /dev/null || echo FAIL; done; done
echo DONE
