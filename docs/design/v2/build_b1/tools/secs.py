import json, collections
d = collections.defaultdict(list)
for l in open('D:/rc_tmp/combat_concepts/D4_N1/fights.jsonl'):
    try: x = json.loads(l)
    except ValueError: continue
    d[(x['tag'], x['policy'], x['node'])].append(x.get('secs', 0))
for k, v in sorted(d.items()):
    print(k, len(v), round(sum(v) / len(v), 1))
