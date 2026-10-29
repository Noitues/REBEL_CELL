import sys; sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_N1')
import report as R
for p in sys.argv[1].split(','):
    for reg in sys.argv[2].split(','):
        print(p, reg, 'old', {k: v for k, v in R.summ(R.fixed('base', p, 1000, reg)).items() if k in ('survive', 'fights', 'hp_end')})
        print(p, reg, 'gen', R.summ(R.runs('base', p, reg, 1000)))
