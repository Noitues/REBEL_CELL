p='D:/rc_tmp/combat_concepts/D4_B1/b1_report.py'; s=open(p).read()
a="json.dump(J, open(HERE + '/b1.json', 'w'), indent=1)\n"
b='''SWEEP = [('c1t3', 3, 30, '1 chip (BURST +1 shot) only'), ('d1t3', 3, 30, '1 Daemon (FREE SOAK x1) only'), ('k3t3', 3, 32, 'T3 veteran with block chips (both SHIELDs +1 block) + FREE SOAK x1 + Rank 2'),
         ('c1t4', 4, 30, '1 chip (BURST +1 shot) only'), ('k4t4', 4, 33, 'T4 veteran with block chips (both SHIELDs + REPAIR +1 block) + FREE SOAK x2 + Rank 3'),
         ('v3t3', 3, 30, 'T3 typical veteran without the rank HP (30)'), ('v4t4', 4, 30, 'T4 typical veteran without the rank HP (30)'), ('v2t2', 2, 30, 'T2 typical veteran without the rank HP (30)')]
J['sweep'] = {}
for tag, k, hp, name in SWEEP:
    o = pools_of(one(tag), 'greedy')
    if all(x in o for x in ('N', 'N-', 'E', 'R')):
        J['sweep'][tag] = dict(tier=k, name=name, **row(o, 'greedy', k, hp)); print('SWEEP', tag, J['sweep'][tag], flush=True)
''' + a
assert s.count(a)==1; s=s.replace(a,b); open(p,'w').write(s)
p='D:/rc_tmp/combat_concepts/D4_B1/b1_tables.py'; s=open(p).read()
a="open('D:/rc_tmp/combat_concepts/D4_B1/b1.md', 'w')"
b='''L += ['', '## Build-size sweep (greedy; what each part of the build is worth)', '', '| tier | build | normal fight | x starting deck | Elite | Rack | run HP | survival (CI) | n |', '|---|---|---|---|---|---|---|---|---|']
for tag, r in J.get('sweep', {}).items():
    s0 = J['t1']['greedy'][str(r['tier'])]['start']['mix']
    L.append(f"| T{r['tier']} | {r['name']} | {pct(r['mix'])} | {round(r['mix'] / s0, 2) if r['mix'] and s0 else '-'} | {f(r['E'])} | {f(r['R'])} | {r['hp']} | {surv(r)} | {nn(r)} |")
''' + a
assert s.count(a)==1; s=s.replace(a,b); open(p,'w').write(s)
print('ok')
