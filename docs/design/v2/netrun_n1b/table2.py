"""Task 2: HP lost per fight (% of run HP 30) from the one pool source (T1, base pools), per policy."""
import sys, statistics as stt
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_N1b')
import n1b
P = n1b.P
out = []
out.append('| policy | fight | n | mean HP lost | % of run HP 30 | sd (pips) | p80 (pips) | share >= 15 HP | share 0 HP |')
out.append('|---|---|---|---|---|---|---|---|---|')
for pol in n1b.POLS:
    for label, sn in (('Router, no Adjuster', 'N-'), ('Router, with Adjuster', 'N'), ('Elite (Adjuster; also the layer-4 Rack)', 'E'), ('final Rack (Adjuster)', 'R')):
        v = P.get(pol, sn); s = sorted(v)
        out.append('| %s | %s | %d | %.2f | %.1f %% | %.2f | %d | %d %% | %d %% |' % (
            n1b.NAME[pol], label, len(v), stt.mean(v), 100 * stt.mean(v) / 30, stt.pstdev(v), s[int(0.8 * (len(s) - 1))],
            round(100 * sum(1 for x in v if x >= 15) / len(v)), round(100 * sum(1 for x in v if x == 0) / len(v))))
    a = stt.mean(P.get(pol, 'N')); b = stt.mean(P.get(pol, 'N-'))
    out.append('| %s | Router, regime mean (1 in 3 with Adjuster) | %d | %.2f | %.1f %% | | | | |' % (n1b.NAME[pol], len(P.get(pol, 'N')) + len(P.get(pol, 'N-')), a / 3 + 2 * b / 3, 100 * (a / 3 + 2 * b / 3) / 30))
out.append('')
out.append('Chance to die at the final Rack by HP on arrival (share of Rack pool fights with loss >= HP):')
out.append('| HP | ' + ' | '.join(n1b.NAME[p] for p in n1b.POLS) + ' |')
out.append('|---|---|---|---|')
for hp in (6, 9, 12, 15, 18, 21, 24, 27, 30):
    out.append('| %d | ' % hp + ' | '.join('%d %%' % round(100 * sum(1 for x in P.get(p, 'R') if x >= hp) / len(P.get(p, 'R'))) for p in n1b.POLS) + ' |')
open('D:/rc_tmp/combat_concepts/D4_N1b/table2.md', 'w').write('\n'.join(out) + '\n')
print('\n'.join(out))
