import sys, time
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_E12b')
import fast
for node in sys.argv[2].split(','):
    for s in range(1, int(sys.argv[3]) + 1):
        t = time.time(); f = fast.play_fight(('E', s, sys.argv[1], 0, 999, node))
        print(node, s, f['lost'], f['nturns'], f['win'], round(time.time() - t, 1), 'hidechk', all(fast.HIDECHK), len(fast.HIDECHK), flush=True)
