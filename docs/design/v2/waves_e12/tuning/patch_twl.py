P = 'D:/rc_tmp/combat_concepts/D4_E12/sim.py'
s = open(P, encoding='utf-8').read()
def rep(a, b):
    global s
    assert s.count(a) == 1, a[:70]
    s = s.replace(a, b)
rep("""        if d is not None and st['twr'][0] == d and 'twd' not in E12: x += st['twr'][1]""",
    """        if d is not None and st['twr'][0] == d and not twdelay(d): x += st['twr'][1]""")
rep("""    elif k == 1 and d == 1 and 'twd' in E12 and st['twr'][0] == 2: x += st['twr'][1]
    return x""", """    elif k == 1 and d == 1 and st['twr'][0] == 2 and twdelay(2): x += st['twr'][1]
    return x


def twdelay(d):
    \"\"\"E12: is a Twist on ring d delayed to the wave's last step? 'twd' (ring +2 only, always delayed) | 'twl' (Twist turns a wave's LAST step before it lands:
    ring +1 at this END TURN, ring +2 at the end of next turn)\"\"\"
    return 'twd' in E12 or ('twl' in E12 and d == 2)""")
rep("""    st['twp'] = st['twr'][1] if ('twd' in E12 and st['twr'][0] == 2) else 0""", """    st['twp'] = st['twr'][1] if (st['twr'][0] == 2 and twdelay(2)) else 0""")
open(P, 'w', encoding='utf-8').write(s); print('ok')
