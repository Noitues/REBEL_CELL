"""N1 patch A: Adjuster presence per fight (node suffix '-' = no Adjuster). Rules otherwise identical to E11."""
p = 'D:/rc_tmp/combat_concepts/D4_E12b/sim.py'
s = open(p, encoding='utf-8').read()
def rep(a, b, n=1):
    global s
    assert s.count(a) == n, (a, s.count(a)); s = s.replace(a, b)
rep("""    r = random.Random(seed * 7919 + 13)
    xw, ngrow, ahp, cu, cw, rp = node_cfg(node)""",
"""    r = random.Random(seed * 7919 + 13)
    noadj = node.endswith('-'); node = node.rstrip('-')     # N1: a trailing '-' = this fight has no Adjuster (same lineup draws)
    xw, ngrow, ahp, cu, cw, rp = node_cfg(node)""")
rep("""              interf=0, challenges=ch, twl=(), use=new_use(), refn=0, ndraw=0, dseed=seed, refl=[], twp=0, setx=None)""",
"""              interf=0, challenges=ch, twl=(), use=new_use(), refn=0, ndraw=0, dseed=seed, refl=[], twp=0, setx=None, noadj=noadj)
    if noadj: st['adj']['hp'] = 0; st['adj']['mx'] = 0""")
rep("""def adj_alive(st): return st['adj']['hp'] > 0""",
"""def adj_alive(st): return st['adj']['hp'] > 0
def adj_down(st): return not adj_alive(st) and not st.get('noadj')     # N1: the Adjuster was killed (a win); never true in a no-Adjuster fight""")
rep("""            if not adj_alive(st): break
        if not adj_alive(st): break
    if not adj_alive(st):
        st['turn'] += 1""", """            if adj_down(st): break
        if adj_down(st): break
    if adj_down(st):
        st['turn'] += 1""")
rep("""    if st['hp'] <= 0: return 'lose'
    if not adj_alive(st): return 'win'""", """    if st['hp'] <= 0: return 'lose'
    if adj_down(st): return 'win'""")
rep("""    if name == 'daemon':
        if not adj_alive(st): return 'met'""", """    if name == 'daemon':
        if adj_down(st): return 'met'""")
open(p, 'w', encoding='utf-8').write(s); print('ok')
