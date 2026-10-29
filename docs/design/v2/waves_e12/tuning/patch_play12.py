P = 'D:/rc_tmp/combat_concepts/D4_E12/play.py'
s = open(P, encoding='utf-8').read()


def rep(a, b, n=1):
    global s
    assert s.count(a) == n, (a[:70], s.count(a))
    s = s.replace(a, b)


rep('"""Playable Tk prototype of Shifting Waves E11', '"""Playable Tk prototype of Shifting Waves E12 (E11 + the SET dial: click the +1 box of the WAVE TURNS strip to set next turn\'s step;\nthe wave on ring +2 then lands where the cyan ticks past the rim show).\nE11 text:')
rep("SETCOL = None", "SETCOL = None") if "SETCOL = None" in s else None
rep("BRACECOL = (235, 240, 250); SOAKCOL = (250, 150, 40)", "BRACECOL = (235, 240, 250); SOAKCOL = (250, 150, 40)\nSETCOL = (80, 230, 255)      # E12: the SET dial (+1 box) and the ring +2 landing ticks")
rep("""        self.soak = set()          # E9: tower slice indices that soak at END TURN (a pip past the block chips the slice instead of your HP)
""", """        self.soak = set()          # E9: tower slice indices that soak at END TURN (a pip past the block chips the slice instead of your HP)
        self.setx = None           # E12: the step this END TURN sets for next turn (None = the printed one)
""")
rep("""    def toggle_soak(self, i):""", """    def end_opt(self, st=None):
        \"\"\"E12: the END TURN option = the soak choice, plus the SET dial when it differs from the printed step\"\"\"
        S = self.S; st = st or self.st; o = self.soak_opt(st)
        if self.setx is None or 'set' not in S.E12 or self.setx not in S.set_choices(st): return o
        return ('set', o, self.setx)

    def next_step(self, st=None):
        \"\"\"E12: next turn's step as the dial shows it (the printed one unless set)\"\"\"
        S = self.S; st = st or self.st
        o = self.end_opt(st)
        return S.split_opt(o)[1] if S.split_opt(o)[1] is not None else S.printed_next(st)

    def cycle_set(self):
        \"\"\"E12: click on the +1 box: printed -> each other value -> printed\"\"\"
        S = self.S
        if 'set' not in S.E12: return
        xs = S.set_choices(self.st)
        if not xs: self.setx = None; return
        seq = [None] + xs
        self.setx = seq[(seq.index(self.setx) + 1) % len(seq)] if self.setx in seq else None

    def view_state(self, st=None):
        \"\"\"E12: a copy of the state with the dial's step written into the printed schedule (for the strip, hover paths and the landing ticks)\"\"\"
        S = self.S; st = st or self.st
        x = S.split_opt(self.end_opt(st))[1]
        if x is None: return st
        v = S.clone(st); v['rsched'] = list(v['rsched']); v['rsched'][st['turn'] - 1 if st.get('hold') else st['turn']] = x
        return v

    def toggle_soak(self, i):""")
# best line: a set never changes this END TURN, so the label lists plain lines only
rep("""            outs = census.enumerate_outcomes(S.g, S.clone(st))[0]
            self._best = (k, outs[0], len(outs), sum(1 for o in outs if o['taken'] == outs[0]['taken']))""",
    """            outs = [o for o in census.enumerate_outcomes(S.g, S.clone(st))[0] if S.split_opt(o['plan'][-1][1])[1] is None]
            self._best = (k, outs[0], len(outs), sum(1 for o in outs if o['taken'] == outs[0]['taken']))""")
rep("    def end_preview(self): return self.S.preview(self.st, self.soak_opt())", "    def end_preview(self): return self.S.preview(self.st, self.end_opt())")
rep("""        opt = self.soak_opt(); pv = S.preview(st, opt); pre = S.clone(st)""", """        opt = self.end_opt(); pv = S.preview(st, opt); pre = S.clone(st)""")
rep("""        self.last = info; self.played = []; self.undo_stack = []; self.stage = 'play'; self.soak = set()""",
    """        self.last = info; self.played = []; self.undo_stack = []; self.stage = 'play'; self.soak = set(); self.setx = None""")
# strip: the +1 box is the SET dial
rep("""        sch = S.schedule(st)
        c.rect((x0, y0, x0 + 196, y0 + 92), fill=(30, 33, 44), outline=F.GREY, width=1, r=6)
        c.text((x0 + 8, y0 + 12), 'WAVE TURNS (all rings)', 11, F.WHITE, True, 'lm')
        for k, v in enumerate(sch):
            x = x0 + 40 + k * 60; tw = k == 0 and (st['twist'] or st.get('twr', (0, 0)) != (0, 0))
            c.rect((x - 24, y0 + 24, x + 24, y0 + 84), outline=F.YEL if tw else F.GREY, width=2 if tw else 1, r=5)
            c.text((x, y0 + 34), 'now' if k == 0 else f'+{k}', 10, F.LIGHT, True, 'mm')""",
    """        sch = S.schedule(self.view_state(st)); dial = 'set' in S.E12 and bool(S.set_choices(st))
        c.rect((x0, y0, x0 + 196, y0 + 92), fill=(30, 33, 44), outline=F.GREY, width=1, r=6)
        c.text((x0 + 8, y0 + 12), 'WAVE TURNS (all rings)', 11, F.WHITE, True, 'lm')
        for k, v in enumerate(sch):
            x = x0 + 40 + k * 60; tw = k == 0 and (st['twist'] or st.get('twr', (0, 0)) != (0, 0))
            setk = k == 1 and dial; changed = setk and self.end_opt(st) != self.soak_opt(st)
            c.rect((x - 24, y0 + 24, x + 24, y0 + 84), fill=(20, 52, 64) if changed else None, outline=SETCOL if setk else (F.YEL if tw else F.GREY), width=3 if setk else (2 if tw else 1), r=5)
            c.text((x, y0 + 34), ('SET +1' if setk else ('now' if k == 0 else f'+{k}')), 10, SETCOL if setk else F.LIGHT, True, 'mm')
            if setk:
                for dy in (-1, 1):       # dial notches above and below the box
                    c.d.polygon([(x - 6, y0 + 54 + dy * 34), (x + 6, y0 + 54 + dy * 34), (x, y0 + 54 + dy * 40)], fill=SETCOL)""")
rep("""    def draw_lineup(self, c, st):""", """    def draw_set_ticks(self, c, st):
        \"\"\"E12: where each ring +2 unit lands (at the end of the turn after next) with the dial's step: cyan ticks past the rim, one per sector,
        hollow while the dial shows the printed step, filled once you set it\"\"\"
        S, F = self.S, self.F
        if 'set' not in S.E12 or S.status(st) or st['done']: return
        v = self.view_state(st); setd = v is not st
        for u in st['rings'][2]['units']:
            s0 = S.arrival_sector(v, 2, u['s']); col = KIND_COL.get(u['kind'], SETCOL)
            for j in range(u['w']):
                a = ang((s0 + j) % S.SECT) + 30 * 0
                p0, p1 = pol(RIM + 8, a), pol(RIM + 22, a)
                c.d.line([p0, p1], fill=SETCOL, width=4 if setd else 2)
                c.d.ellipse((p1[0] - 4, p1[1] - 4, p1[0] + 4, p1[1] + 4), fill=col if setd else None, outline=SETCOL, width=2)

    def draw_lineup(self, c, st):""")
rep("""        self.draw_landing_rim(c, st)
        if trig:""", """        self.draw_landing_rim(c, st)
        self.draw_set_ticks(c, st)
        if trig:""")
rep("""                d, s, u = f; pts = S.hover_path(st, d, s); fz = S.fate(st).get(hover, ('waits', None))""",
    """                d, s, u = f; vs = self.view_state(st); pts = S.hover_path(vs, d, s); fz = S.fate(vs).get(hover, ('waits', None))""")
rep("""        pv = S.preview(st, self.soak_opt(st)) if (show_end or hyp is not None) and not self.over else None""",
    """        pv = S.preview(st, self.end_opt(st)) if (show_end or hyp is not None) and not self.over else None""")
rep("""            c.text((x0, y + 16), 'click a tower slice: it soaks (orange chevrons) - pips past its block chip it instead of your HP', 10, SOAKCOL, False, 'lm')""",
    """            c.text((x0, y + 16), 'click a tower slice: it soaks (orange chevrons) - pips past its block chip it instead of your HP', 10, SOAKCOL, False, 'lm')
            if 'set' in S.E12: c.text((x0, y + 32), 'click SET +1: next turn\\'s step (0 / 1 / 2); cyan ticks = where ring +2 lands at the end of the turn after next', 10, SETCOL, False, 'lm')""")
# selftest: set options
rep("""            o = want_soak if seed <= 2 else rr.choice(opts)
            g.soak = set() if o is None else (set(range(S.SECT)) if o == 'all' else set(o))
            assert g.soak_opt() == (o if S.SOAK != 'stance' or o is None else 'all'), ('soak option round trip', o, g.soak_opt())""",
    """            o = want_soak if seed <= 2 else rr.choice(opts)
            so, sx = S.split_opt(o)
            g.soak = set() if so is None else (set(range(S.SECT)) if so == 'all' else set(so))
            g.setx = None
            if sx is not None:                    # E12: drive the dial with clicks until it shows the set value
                for _ in range(4):
                    if g.setx == sx: break
                    g.cycle_set()
                nset[0] += 1
                g.render(); vs = g.view_state()
                if vs['rings'][2]['units']: nset[1] += 1
                assert g.next_step() == sx and S.schedule(vs)[1] == sx, 'SET dial round trip'
            assert g.end_opt() == (o if S.SOAK != 'stance' or so is None else ('all' if sx is None else ('set', 'all', sx))), ('end option round trip', o, g.end_opt())
            so = o""")
rep("""            if o is not None: nsoak[0] += 1""", """            if S.split_opt(o)[0] is not None: nsoak[0] += 1""")
rep("""    total = 0; trig = 0; nsoak = [0, 0]; nbrace = 0; nref = 0; nbest = 0""", """    total = 0; trig = 0; nsoak = [0, 0]; nbrace = 0; nref = 0; nbest = 0; nset = [0, 0]""")
rep("""                outs = census.enumerate_outcomes(S.g, S.clone(g.st))[0]
                assert bo['taken'] == min(x['taken'] for x in outs), 'BEST line is not the least-HP line'""",
    """                outs = census.enumerate_outcomes(S.g, S.clone(g.st))[0]
                assert bo['taken'] == min(x['taken'] for x in outs), 'BEST line is not the least-HP line'
                assert S.split_opt(bo['plan'][-1][1])[1] is None, 'BEST label shows a set option'""")
rep("""                plan = [x for x in full if x[0] != 'end']; want_soak = full[-1][1]""", """                plan = [x for x in full if x[0] != 'end']; want_soak = S.split_opt(full[-1][1])[0]""")
rep("""          f'{nsoak[1]} soak options checked preview == resolve)')""", """          f'{nsoak[1]} END TURN options checked preview == resolve, {nset[0]} turns ended with the SET dial ({nset[1]} with ring +2 landing ticks drawn))')""")
# window: click on the +1 box
rep("""        si = g.slice_at_xy(e.x, e.y)
        if si is not None and not ui['card'] and S.SOAK != 'off':""", """        bx = STRIP['x'] + 40 + 60
        if not ui['card'] and abs(e.x - bx) <= 24 and STRIP['y'] + 14 <= e.y <= STRIP['y'] + 94 and 'set' in S.E12:
            g.cycle_set(); ui['cache'].clear(); refresh(); return
        si = g.slice_at_xy(e.x, e.y)
        if si is not None and not ui['card'] and S.SOAK != 'off':""")
rep("""        k = (S.key(g.st), ui['hover'], ui['card'], ui['hyp'], g.stage, g.over is not None, tuple(sorted(g.soak)))""",
    """        k = (S.key(g.st), ui['hover'], ui['card'], ui['hyp'], g.stage, g.over is not None, tuple(sorted(g.soak)), g.setx)""")
# shot: show the dial set (the step lookahead-3 would pick is too slow here; the first other value), so the ticks are filled
rep("""    ids = [u['id'] for d, u in S.board_units(g.st) if not hyp or u['id'] != hyp[1]]
    im = g.render(hover=ids[0] if ids else None, hyp=hyp)""", """    if 'set' in S.E12 and S.set_choices(g.st) and os.environ.get('E_SHOTSET', '1') == '1': g.cycle_set()
    ids = [u['id'] for d, u in S.board_units(g.st) if not hyp or u['id'] != hyp[1]]
    ids = [i for i in ids if any(u['id'] == i for u in g.st['rings'][2]['units'])] + [i for i in ids if not any(u['id'] == i for u in g.st['rings'][2]['units'])]
    im = g.render(hover=ids[0] if ids else None, hyp=hyp)""")
rep("""    o = best[-1][1] if not br else None""", """    o = S.split_opt(best[-1][1])[0] if not br else None""")
open(P, 'w', encoding='utf-8').write(s)
print('ok')
