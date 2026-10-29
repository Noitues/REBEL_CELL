p='D:/rc_tmp/combat_concepts/D4_B1/b1_report.py'; s=open(p).read()
s=s.replace("'fights_look.jsonl', 'fights_sweep.jsonl')", "'fights_look.jsonl', 'fights_sweep.jsonl', 'fights_bugtop.jsonl')")
a="    d = dict(N=a, Nm=b, mix=mix,"
b="""    se = None
    if a is not None and b is not None and len(o['N']) > 1 and len(o['N-']) > 1:
        se = round((stt.variance(o['N']) / len(o['N']) / 9 + 4 * stt.variance(o['N-']) / len(o['N-']) / 9) ** 0.5, 2)
    d = dict(N=a, Nm=b, mix=mix, se=se,"""
assert s.count(a)==1; s=s.replace(a,b); open(p,'w').write(s)
p='D:/rc_tmp/combat_concepts/D4_B1/b1_tables.py'; s=open(p).read()
a="def pct(x): return '-' if x is None else f'{x} ({round(100 * x / 30, 1)} %)'"
assert a in s
s=s.replace(a, a + "\ndef pse(r): return '-' if r['mix'] is None else f\"{r['mix']} +/- {r['se']} ({round(100 * r['mix'] / 30, 1)} %)\"")
s=s.replace("{pct(r['mix'])}", "{pse(r)}"); open(p,'w').write(s); print('ok')
