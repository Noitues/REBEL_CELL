import sys, os, glob, json, collections
sys.dont_write_bytecode = True
c = collections.Counter(); src = collections.defaultdict(set)
for fn in glob.glob('D:/rc_tmp/combat_concepts/D4_M2/pools/*.jsonl') + glob.glob('D:/rc_tmp/combat_concepts/D4_M2/t/pools/*.jsonl') + glob.glob('D:/rc_tmp/combat_concepts/D4_M7/t/pools/*.jsonl') + glob.glob('D:/rc_tmp/combat_concepts/D4_M8/t/pools/*.jsonl'):
    for line in open(fn):
        try: x = json.loads(line)
        except ValueError: continue
        k = (x['tag'], x['policy'], x['node']); c[k] += 1; src[k].add(fn.split('combat_concepts/')[1].split('pools')[0])
for k in sorted(c):
    print(k, c[k], sorted(src[k]))
