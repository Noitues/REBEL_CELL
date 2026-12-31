import sys
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_E12b')
import fast
print([fast.play_fight(('E', s, sys.argv[1], 0, None, 'N'))['lost'] for s in range(1, 11)])
