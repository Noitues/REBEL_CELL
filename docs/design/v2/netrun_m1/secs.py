import json,glob,collections,statistics as st
d=collections.defaultdict(list)
for fn in glob.glob('pools/*.jsonl'):
    for l in open(fn):
        x=json.loads(l); d[(x['tag'],x['policy'],x['node'])].append(x['secs'])
for k in sorted(d):
    if k[0] in('fx','ch','ch_ex','ch_exall','gap_ch'): print(k,len(d[k]),round(st.mean(d[k]),1))
