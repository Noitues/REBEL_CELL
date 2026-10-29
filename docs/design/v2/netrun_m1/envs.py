import json,glob
seen={}
for fn in glob.glob('pools/*.jsonl'):
    for l in open(fn):
        x=json.loads(l); k=(x['tag'],x['policy'],x['node'],json.dumps(x['env'],sort_keys=True))
        seen[k]=seen.get(k,0)+1
for k in sorted(seen):
    if k[0] in('fx','ch','ch_ex','ch_exall','gap_ch'): print(k,seen[k])
