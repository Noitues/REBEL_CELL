"""Playable Tk prototype of Shifting Waves E12 (E11 + the SET dial: click the +1 box of the WAVE TURNS strip to set next turn's step;
the wave on ring +2 then lands where the cyan ticks past the rim show).
E11 text: (from D4_E10/play.py; E11 removes the Trace meter and every Trace cost, and draws the operative's
RUN HP as pips that carry from fight to fight: green = left, red = lost this fight, grey = lost earlier in the netrun; --netrun adds a run strip).
(E10 added the HP-first BEST LINE label, the Trigger-kill refund pop, landing bezel arcs,
hollow growth chevrons, the Adjuster as a body on its ring and a shield icon on SHIELD slices; E9 added Brace, the soak choice and slice hover readouts).  Gameplay only, spinner-only board, and every count is a pip:
HP = segments along a unit's arc, hit = 1-4 chevrons on its inward edge (one set per covered sector), shield = a cyan bracket of pips over
the segments, armor = a steel rim with notches, sealed = hatched with a padlock, tower slices = segment bars, player HP = segments around
the core, RAM / landing / Trigger damage / steps = pips or chevrons. Digits appear only in the small hover readout (and the side log).

    python play.py [--seed N]                       open the window
    python play.py --selftest                        no window: seeded fights, preview == resolve every turn (and every Trigger path, every soak choice)
    python play.py --shot shots/x.png [--seed N] [--netrun]   render one board (a Trigger path preview when one is legal, a hover readout) to a PNG, no window;
                                                     --netrun plays the run greedy up to the seed's fight node and adds the run-HP strip

The rules are this folder's sim.py (imported, never copied).
"""
import sys, os, random, math, importlib.util

HERE = os.path.dirname(os.path.abspath(__file__))
CONCEPTS = os.path.dirname(HERE)
COMMON = os.path.join(CONCEPTS, '_common_K')
BOARD_W, BOARD_H = 1280, 660
CX, CY = 360, 350
R_TOWER = 96
RING_IN = [108, 164, 220]; RING_W = 50
RIM = RING_IN[-1] + RING_W            # 270: outer edge of ring 2
KIND_COL = {'Packet': (232, 70, 70), 'Worm': (250, 150, 40), 'Jammer': (170, 120, 255), 'Payload': (255, 80, 200), 'Ring': (120, 220, 255), 'Adjuster': (245, 205, 50)}
SL_COL = {'SHIELD': (60, 140, 230), 'BULWARK': (60, 140, 230), 'THORN': (60, 140, 230), 'TURRET': (40, 205, 225), 'BURST': (40, 225, 160),
          'RAILGUN': (40, 225, 160), 'DECOY': (150, 150, 160), 'REPAIR': (110, 210, 130), 'CACHE': (200, 200, 120)}
SL_ABBR = {'SHIELD': 'SHD', 'BULWARK': 'BLW', 'THORN': 'THN', 'TURRET': 'TUR', 'BURST': 'BST', 'RAILGUN': 'RLG', 'DECOY': 'DCY', 'REPAIR': 'REP', 'CACHE': 'CCH'}
REWARD = {'scrap': 'SCRAP', 'card': 'CARD', 'daemon': 'DAEMON', 'clean': 'CLEAN'}
STATE_COL = {'met': (90, 200, 120), 'failed': (232, 70, 70), 'open': (160, 166, 180)}
STRIP = dict(x=730, y=64)
REPR = dict(mode='a')       # --repr a (segments + chevron stacks, art-pass pick) | m (charge-fill body + strand tracers)
LOSTCOL = (200, 60, 60)   # E11: run HP lost this fight
NODE_NAME = {'N': 'ROUTER', 'E': 'ELITE', 'R': 'SERVER RACK', 'REST': 'REST'}
SHCOL = (60, 230, 255); STEEL = (175, 185, 200); HPCOL = (90, 220, 130); EMPTY = (64, 68, 82); ORANGE = (250, 150, 40)
CREAM = (245, 232, 196); HITCOL = (255, 72, 72)     # art-pass option A: unit HP = cream segments, hit = red chevron stack
BRACECOL = (235, 240, 250); SOAKCOL = (250, 150, 40)
SETCOL = (80, 230, 255)      # E12: the SET dial (+1 box) and the ring +2 landing ticks
GROWCOL = (255, 120, 200); REFCOL = (255, 225, 90)    # E10: grown chevrons = hollow pink chevrons; refund pop = gold burst  # E9: Brace = a white bracket over the slice; soak = orange chevrons from the slice into its own bar


def _load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec); sys.modules[name] = mod; spec.loader.exec_module(mod)
    return mod


def load_rules(folder=HERE):
    if COMMON not in sys.path: sys.path.insert(0, COMMON)
    S = _load('sim', os.path.join(folder, 'sim.py'))
    F = _load('gfx', os.path.join(COMMON, 'gfx.py'))
    return S, F, os.path.join(folder, 'rules.md')


def ang(s): return -90 + 60 * s
def pol(r, deg, cx=CX, cy=CY): return (cx + r * math.cos(math.radians(deg)), cy + r * math.sin(math.radians(deg)))
def dark(c, f=0.35): return tuple(int(v * f) for v in c)


def ring_mid(d): return RING_IN[d] + RING_W / 2


def annulus(c, r0, r1, a0, a1, fill=None, outline=None, width=2, steps=None):
    steps = steps or max(4, int(abs(a1 - a0) / 4))
    pts = [pol(r1, a0 + (a1 - a0) * i / steps) for i in range(steps + 1)] + [pol(r0, a1 - (a1 - a0) * i / steps) for i in range(steps + 1)]
    c.d.polygon(pts, fill=fill, outline=outline, width=width)


def arc_line(c, r, a0, a1, col, width=2):
    c.d.arc((CX - r, CY - r, CX + r, CY + r), a0, a1, fill=col, width=width)


# ---------------------------------------------------------------- pip primitives (no digits)
def arc_segments(c, r0, r1, a0, a1, total, filled, col, gap=2.0, off=EMPTY, fill_off=None):
    """`total` segments between angles a0..a1 (degrees) on the band r0..r1; the first `filled` are solid"""
    if total <= 0: return
    span = (a1 - a0) / total
    for i in range(total):
        b0 = a0 + i * span + gap / 2; b1 = a0 + (i + 1) * span - gap / 2
        if i < filled: annulus(c, r0, r1, b0, b1, fill=col, outline=col, width=1, steps=3)
        else: annulus(c, r0, r1, b0, b1, fill=fill_off, outline=off, width=1, steps=3)


def chevrons(c, r, a, n, col, size=7, gap=7):
    """n chevrons (V shapes) stacked radially at angle a, pointing inward, the first at radius r (moving outward)"""
    for i in range(n):
        rr = r + i * gap
        tip = pol(rr - size * 0.55, a); l = pol(rr + size * 0.4, a - size * 0.9 * 60 / max(60, rr)); rt = pol(rr + size * 0.4, a + size * 0.9 * 60 / max(60, rr))
        c.d.line([l, tip, rt], fill=col, width=3)


def chevron_hollow(c, rr, a, col, size=7):
    """one hollow chevron (an outlined arrowhead pointing inward) at radius rr, angle a: a grown hit pip"""
    w = size * 0.95 * 60 / max(60, rr)
    pts = [pol(rr - size * 0.6, a), pol(rr + size * 0.45, a - w), pol(rr + size * 0.1, a), pol(rr + size * 0.45, a + w)]
    c.d.polygon(pts, fill=None, outline=col, width=2)


def shield_icon(c, x, y, col, s=6):
    """a small heater shield (SHIELD slices)"""
    pts = [(x - s, y - s), (x + s, y - s), (x + s, y + s * 0.2), (x, y + s * 1.25), (x - s, y + s * 0.2)]
    c.d.polygon(pts, fill=dark(col, 0.55), outline=(235, 240, 250), width=2)
    c.d.line([(x, y - s + 2), (x, y + s)], fill=(235, 240, 250), width=1)


def burst(c, x, y, col=REFCOL, r0=7, r1=12, n=8):
    for k in range(n):
        a = 360 * k / n
        c.d.line([pol(r0, a, x, y), pol(r1, a, x, y)], fill=col, width=2)


def refund_pop(c, x, y, kind, card=None, ghost=False):
    """E10 Trigger-kill refund: a RAM pip (cyan dot) or a card that pops out of a gold burst; ghost = previewed, not yet happened"""
    col = REFCOL if not ghost else dark(REFCOL, 0.8)
    burst(c, x, y, col)
    if kind == 'ram':
        c.d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(40, 205, 225) if not ghost else None, outline=(40, 205, 225), width=2)
    else:
        c.rect((x - 5, y - 7, x + 5, y + 7), fill=(64, 200, 224) if not ghost else None, outline=(235, 240, 250), width=2, r=2)
        if card: c.text((x + 9, y), card, 9, (235, 240, 250), True, 'lm')


def pip_row(c, x, y, n, col, r=4, gap=10, total=None, off=EMPTY):
    total = n if total is None else total
    for i in range(total):
        cx = x + i * gap
        if i < n: c.d.ellipse((cx - r, y - r, cx + r, y + r), fill=col, outline=col)
        else: c.d.ellipse((cx - r, y - r, cx + r, y + r), outline=off, width=1)
    return x + total * gap


def hp_strip(c, x, y, total, hp, hp0, w=6, h=10, gap=2):
    """E11 run HP as pips, left to right: green = left, red = lost this fight (down from hp0), grey = lost earlier in the netrun"""
    for i in range(total):
        col = HPCOL if i < hp else (LOSTCOL if i < hp0 else EMPTY)
        xx = x + i * (w + gap)
        c.d.rectangle((xx, y - h // 2, xx + w, y + h // 2), fill=col)
    return x + total * (w + gap)


def run_strip(c, S, F, run, x, y, step=90, w=84):
    """E11 --netrun: the netrun's nodes left to right (done / here / ahead), each fight with the run HP it started and ended with"""
    c.text((x, y - 18), 'NETRUN', 12, F.WHITE, True, 'lm')
    for k, node in enumerate(run['nodes']):
        xx = x + k * step; here = k == run['idx']; done = k < run['idx']
        col = F.YEL if here else ((110, 210, 130) if done else (120, 126, 140))
        c.rect((xx, y, xx + w, y + 40), fill=(30, 33, 44), outline=col, width=3 if here else 1, r=5)
        c.text((xx + w // 2, y + 12), NODE_NAME.get(node, node), 10, col, True, 'mm')
        h = run['hist'][k] if k < len(run['hist']) else None
        if h:
            n_in, n_out = h[1], h[2]
            pip_row(c, xx + 10, y + 29, max(0, n_in - n_out), F.RED, r=2, gap=6) if n_in > n_out else None
            if h[3]: pip_row(c, xx + 10, y + 29, h[3], HPCOL, r=2, gap=6)
        if k + 1 < len(run['nodes']): c.d.line([(xx + w, y + 20), (xx + step, y + 20)], fill=(120, 126, 140), width=2)


def seg_bar(c, x, y, total, filled, col, w=8, h=10, gap=2, off=EMPTY):
    """horizontal segment bar centered at x (one block per pip)"""
    W = total * (w + gap) - gap; x0 = x - W / 2
    for i in range(total):
        b = (x0 + i * (w + gap), y - h / 2, x0 + i * (w + gap) + w, y + h / 2)
        c.rect(b, fill=col if i < filled else None, outline=col if i < filled else off, width=1)


def padlock(c, x, y, col=(220, 225, 235), s=7):
    c.d.arc((x - s * 0.7, y - s * 1.6, x + s * 0.7, y - s * 0.2), 180, 360, fill=col, width=2)
    c.rect((x - s, y - s * 0.5, x + s, y + s * 0.9), fill=dark(col, 0.6), outline=col, width=2)
    c.d.ellipse((x - 1.5, y - 1, x + 1.5, y + 2), fill=col)


def drops(c, x, y, n, col=(232, 70, 70), gap=8):
    """n small red diamonds (HP to you)"""
    for i in range(n):
        px = x + i * gap
        c.d.polygon([(px, y - 4), (px + 3, y), (px, y + 4), (px - 3, y)], fill=col)
    return x + n * gap


# ---------------------------------------------------------------- game controller (no Tk)
class Game:
    def __init__(self, S, F, seed, hp=None, node='N', run=None):
        self.S, self.F = S, F
        self.run = run             # E11: None, or dict(nodes=[...], idx=fight index, hist=[(node, hp_in, hp_out, healed)])
        self.new_fight(seed, hp, node)

    def new_fight(self, seed, hp=None, node='N'):
        S = self.S
        self.seed = seed; self.st = S.new(seed, hp, node); self.rng = random.Random(seed)
        S.start_turn(self.st, self.rng)
        self.undo_stack = []; self.played = []; self.last = None; self.over = None; self.stage = 'play'; self.mismatch = []
        self.soak = set()          # E9: tower slice indices that soak at END TURN (a pip past the block chips the slice instead of your HP)
        self.setx = None           # E12: the step this END TURN sets for next turn (None = the printed one)

    def soak_opt(self, st=None):
        """the END TURN option for the slices the player marked to soak (None = every pip past the block costs HP)"""
        S = self.S; st = st or self.st
        if S.SOAK == 'off' or not self.soak: return None
        if S.SOAK == 'stance': return 'all'
        return tuple(sorted(self.soak))

    def end_opt(self, st=None):
        """E12: the END TURN option = the soak choice, plus the SET dial when it differs from the printed step"""
        S = self.S; st = st or self.st; o = self.soak_opt(st)
        if self.setx is None or 'set' not in S.E12 or self.setx not in S.set_choices(st): return o
        return ('set', o, self.setx)

    def next_step(self, st=None):
        """E12: next turn's step as the dial shows it (the printed one unless set)"""
        S = self.S; st = st or self.st
        o = self.end_opt(st)
        return S.split_opt(o)[1] if S.split_opt(o)[1] is not None else S.printed_next(st)

    def cycle_set(self):
        """E12: click on the +1 box: printed -> each other value -> printed"""
        S = self.S
        if 'set' not in S.E12: return
        xs = S.set_choices(self.st)
        if not xs: self.setx = None; return
        seq = [None] + xs
        self.setx = seq[(seq.index(self.setx) + 1) % len(seq)] if self.setx in seq else None

    def view_state(self, st=None):
        """E12: a copy of the state with the dial's step written into the printed schedule (for the strip, hover paths and the landing ticks)"""
        S = self.S; st = st or self.st
        x = S.split_opt(self.end_opt(st))[1]
        if x is None: return st
        v = S.clone(st); v['rsched'] = list(v['rsched']); v['rsched'][st['turn'] - 1 if st.get('hold') else st['turn']] = x
        return v

    def toggle_soak(self, i):
        if self.S.SOAK == 'stance': self.soak = set() if self.soak else set(range(self.S.SECT))
        elif i in self.soak: self.soak.discard(i)
        else: self.soak.add(i)

    def best_line(self, st=None):
        """E10: the planner's BEST line by the HP-first score (HP lost first, then slice pips, then damage as a tie-break), cached by state"""
        S = self.S; st = st or self.st
        k = S.key(st)
        if getattr(self, '_best', (None,))[0] != k:
            import census
            outs = [o for o in census.enumerate_outcomes(S.g, S.clone(st))[0] if S.split_opt(o['plan'][-1][1])[1] is None]
            self._best = (k, outs[0], len(outs), sum(1 for o in outs if o['taken'] == outs[0]['taken']))
        return self._best[1:]

    def best_text(self, st=None):
        o, n, ntie = self.best_line(st)
        cards = [f'{a[0]}' for a in o['plan'] if a[0] != 'end']; e = o['plan'][-1][1]
        soak = '' if e is None else (' soak all' if e == 'all' else ' soak ' + ','.join(self.st['wheel'][i]['t'] for i in e))
        return (f'BEST LINE (HP first): {", ".join(cards) or "no cards"} + END{soak}  ->  take {o["taken"]} HP, slices -{max(0, o["slost"])}, deal {o["dealt"]}'
                f'   ({ntie} of {n} lines take {o["taken"]} HP)')

    def acts(self): return self.S.actions(self.st)
    def hand_cards(self): return sorted(self.st['hand'], key=lambda n: (n in self.S.WAVE_CARDS, n))
    def card_actions(self, card): return [a for a in self.acts() if a[0] == card]

    def unit_text(self, uid, st=None):
        S = self.S; st = st or self.st
        if uid == 0:
            d, s, a = S.adjuster(st); return f'Adjuster (ring {self.dname(d)}, sector {s}, hp {a["hp"]})'
        f = S.find_unit(st, uid)
        if not f: return f'unit #{uid}'
        d, s, u = f
        secs = ','.join(str(x) for x in S.covers(u))
        return f'{u["kind"]} x{u["w"]} (ring {self.dname(d)}, sectors {secs}, hp {u["hp"]}' + (f' +{u["sh"]} shield' if u['sh'] else '') + f', hit {S.unit_hit(u)}/slice)'

    @staticmethod
    def dname(d): return 'NOW' if d == 0 else f'+{d}'

    def label(self, a):
        c, arg = a
        if c in ('Nudge', 'Spin2', 'Spin3'): return f'turn tower {arg:+d} ({"clockwise" if arg > 0 else "counter-clockwise"})'
        if c in ('Strike', 'Pull', 'Trigger'): return self.unit_text(arg)
        if c == 'Shove': return f'{self.unit_text(arg[0])} -> {"+1 (cw)" if arg[1] > 0 else "-1 (ccw)"}'
        if c == 'Stall': return f'ring {self.dname(arg)}'
        if c == 'Twist':
            if isinstance(arg, int): return f'whole wave turns {arg:+d} extra this turn'
            return f'ring {self.dname(arg[0])} turns {arg[1]:+d} extra'
        if c == 'Firewall': return f'sector {arg}'
        if c == 'Hold': return 'this turn the waves do not turn (the schedule shifts one turn later)'
        if c == 'Brace': return f'brace slice {self.st["wheel"][arg]["t"]} (now facing sector {self.S.sector_of(self.st, arg)})'
        return str(arg)

    def play(self, a):
        assert a in self.acts(), f'illegal play {a}'
        S = self.S
        tp = S.trigger_preview(self.st, a[1]) if a[0] == 'Trigger' else None
        self.undo_stack.append(S.clone(self.st))
        n0 = len(self.st['tlog'])
        S.apply(self.st, a)
        if tp is not None:
            got = S.tlog_as_preview(self.st['tlog'][n0:])
            if got != tp: self.mismatch.append(('trigger', self.st['turn'], tp, got))
        self.played.append(f'{a[0]} {self.label(a)}'); self.stage = 'play'

    def can_undo(self): return bool(self.undo_stack) and self.over is None

    def undo(self):
        if not self.can_undo(): return False
        self.st = self.undo_stack.pop(); self.played.pop(); self.stage = 'play'
        return True

    def hyp(self, a):
        c = self.S.clone(self.st); self.S.apply(c, a)
        return c, self.S.preview(c, self.soak_opt(c))

    def end_preview(self): return self.S.preview(self.st, self.end_opt())

    def end_turn(self):
        S, st = self.S, self.st
        opt = self.end_opt(); pv = S.preview(st, opt); pre = S.clone(st)
        S.end_turn(st, opt)
        got = (st['dealt'], st['taken'], st['kills'], st['raw'], st['hp'])
        want = (pv['dealt'], pv['taken'], pv['kills'], pv['raw'], pv['hp'])
        ok = got == want and pv['wheel'] == tuple((w['hp'], w['jam']) for w in st['wheel']) and pv['log'] == st['elog']
        if not ok: self.mismatch.append((pre['turn'], want, got))
        info = dict(pre=pre, log=list(st['elog']), played=list(self.played), dealt=st['dealt'], taken=st['taken'], preview_ok=ok,
                    turn=pre['turn'], adj_before=S.adj_hp(pre), adj_after=S.adj_hp(st), slost=pv['slost'])
        self.last = info; self.played = []; self.undo_stack = []; self.stage = 'play'; self.soak = set(); self.setx = None
        res = S.status(st)
        if not res and st['turn'] > S.TURN_CAP: res = 'cap'
        if res: self.over = dict(kind=res, hp=st['hp'], slice_lost=S.lost(st), lost=st['hp0'] - st['hp'], turn=pre['turn'], stars=S.stars(st), adj=not S.adj_alive(st))
        else: S.start_turn(st, self.rng)
        return info

    def log_lines(self, lg):
        out = []
        for e in lg:
            k = e[0]
            if k == 'fire':
                if e[3] is None: continue
                out.append(f'{e[2]} (sector {e[1]}) shoots {e[3]}: -{e[4]}' + (' (blocked)' if e[4] == 0 else ''))
            elif k == 'repair': out.append(f'REPAIR mends sector {e[2]}: slice +{e[3]}')
            elif k == 'fw': out.append(f'Firewall burns {e[2]} in sector {e[1]}: -{e[3]}' + (' (dies)' if e[4] else ''))
            elif k == 'lock': out.append(f'TRACE lockdown: -{e[1]} HP')
            elif k == 'trig_unit': out.append(f'triggered hit in sector {e[1]} strikes {e[4]} (ring {self.dname(e[2])}): -{e[5]} (hp {e[6]} -> {e[7]}, shield {e[8]} -> {e[9]})')
            elif k == 'trig_tower': out.append(f'triggered hit in sector {e[1]} lands on the tower: {e[3]}')
            elif k == 'trig_refund': out.append(f'Trigger kill refund ({e[1]}): ' + ('+1 RAM' if e[2] is None else f'draw {e[2]}'))
            elif k == 'hit':
                parts = []
                if e[16]: out.append(f'{e[2]} {e[4]} -> sector {e[3]} {e[9]}: BRACED, blocked entirely'); continue
                if e[13]: parts.append(f'turn rider -{e[13]}')
                if e[6]: parts.append(f'slice absorbs {e[6]}')
                if e[15]: parts.append(f'slice soaks {e[15]}')
                parts.append(f'{e[7]} to HP' if e[7] else 'no HP lost')
                parts.append(f'slice {e[10]} -> {e[11]}')
                if e[8]: parts.append(f'worm wear {e[8]}')
                out.append(f'{e[2]} {e[4]} -> sector {e[3]} {e[9]}: ' + ', '.join(parts))
        return out or ['(nothing happens)']

    def preview_summary(self, pv, st=None):
        S = self.S; st = st or self.st
        n, rep = S.cost_line(pv)
        return (f'deal {pv["dealt"]} (Adjuster {S.adj_hp(st)} -> {pv["ahp"]})  take {pv["taken"]} (HP {st["hp"]} -> {pv["hp"]})  '
                f'slice HP {"-" + str(n) if n > 0 else "0"}')

    def preview_pips(self, c, x, y, pv, st=None):
        """the end-turn preview as pip rows: deal (yellow), HP to you (red), slice pips lost (orange)"""
        S, F = self.S, self.F; st = st or self.st
        rows = [('deal', pv['dealt'], F.YEL), ('take', pv['taken'], F.RED), ('slices', max(0, pv['slost']), ORANGE)]
        for i, (lab, n, col) in enumerate(rows):
            yy = y + 16 * i
            c.text((x, yy), lab, 10, F.LIGHT, True, 'lm')
            pip_row(c, x + 50, yy, min(n, 24), col, r=4, gap=10)

    # ---- board geometry
    def unit_xy(self, d, u):
        a0 = ang(u['s']) - 30; a1 = a0 + 60 * u['w']
        return pol(ring_mid(d), (a0 + a1) / 2)

    def adj_xy(self, st=None):
        S = self.S; st = st or self.st
        d, s, a = S.adjuster(st)
        return pol(RING_IN[min(d, 2)] + RING_W + 1, ang(s))         # E10: the body sits on its ring's outer edge, centered on its sector

    def slice_at_xy(self, mx, my):
        """tower slice index under the mouse, else None"""
        r = math.hypot(mx - CX, my - CY)
        if not (30 <= r <= R_TOWER): return None
        a = math.degrees(math.atan2(my - CY, mx - CX)); sec = int(((a + 90 + 30) % 360) // 60)
        return self.S.slice_at(self.st, sec)

    def unit_at(self, mx, my):
        """uid under the mouse (0 = Adjuster), else None"""
        S = self.S
        ax, ay = self.adj_xy()
        if S.adj_alive(self.st) and math.hypot(mx - ax, my - ay) <= 14: return 0
        r = math.hypot(mx - CX, my - CY); a = math.degrees(math.atan2(my - CY, mx - CX))
        sec = int(((a + 90 + 30) % 360) // 60)
        for d in range(S.NRING):
            if RING_IN[d] <= r <= RING_IN[d] + RING_W:
                u = S.cells(self.st['rings'][d])[sec]
                return u['id'] if u else None
        return None

    def target_points(self, card):
        S = self.S
        pts = {}
        for a in self.card_actions(card):
            c, arg = a; ps = []
            if c in ('Strike', 'Pull', 'Trigger'):
                if arg == 0: ps = [self.adj_xy()]
                else:
                    f = S.find_unit(self.st, arg); ps = [self.unit_xy(f[0], f[2])] if f else []
            elif c == 'Shove':
                f = S.find_unit(self.st, arg[0])
                a0 = ang(f[2]['s']) - 30; a1 = a0 + 60 * f[2]['w']
                ps = [pol(ring_mid(f[0]), a1 - 8 if arg[1] > 0 else a0 + 8)]
            elif c == 'Stall': ps = [pol(ring_mid(arg), -120)]
            elif c == 'Twist':
                if isinstance(arg, int): ps = [(STRIP['x'] + (40 if arg < 0 else 100), STRIP['y'] + 64)]
                else: ps = [pol(ring_mid(arg[0]), -120 + (10 if arg[1] > 0 else -10))]
            elif c == 'Firewall': ps = [pol(RING_IN[0] - 6, ang(arg))]
            elif c == 'Hold': ps = [(STRIP['x'] + 40, STRIP['y'] + 58)]
            elif c == 'Brace': ps = [pol(R_TOWER * 0.64, ang(S.sector_of(self.st, arg)))]
            for p in ps: pts.setdefault((round(p[0]), round(p[1])), []).append(a)
        return [(x, y, v) for (x, y), v in pts.items()]

    # ---- drawing
    def draw_tower(self, c, st, delta=None):
        S, F = self.S, self.F
        for s in range(S.SECT):
            sl = st['wheel'][S.slice_at(st, s)]; col = SL_COL[sl['t']]
            broken = sl['hp'] <= 0
            a0, a1 = ang(s) - 30 + 1, ang(s) + 30 - 1
            c.d.pieslice((CX - R_TOWER, CY - R_TOWER, CX + R_TOWER, CY + R_TOWER), a0, a1, fill=(30, 32, 40) if broken else dark(col, 0.45),
                         outline=(170, 120, 255) if sl['jam'] else col, width=3 if sl['jam'] else 2)
            x, y = pol(R_TOWER * 0.64, ang(s))
            c.text((x, y - 9), SL_ABBR[sl['t']], 11, (90, 90, 100) if broken else (240, 240, 245), True, 'mm')
            if SL_ABBR[sl['t']] in ('SHD', 'BLW', 'THN') and not broken: shield_icon(c, x, y + 8, col)       # E10: SHIELD slices carry a shield icon
            # slice HP as a segment bar along the slice's outer arc (filled = HP left); the preview change in red / green outline
            # slice HP (designer: option H): thin floating green bar segments over the slice; 2 HP = intact / cracked / broken
            arc_segments(c, R_TOWER - 12, R_TOWER - 8, a0 + 9, a1 - 9, sl['mx'], sl['hp'], HPCOL, gap=6, off=(40, 70, 52), fill_off=None)
            if 0 < sl['hp'] < sl['mx']:          # cracked
                p0 = pol(R_TOWER * 0.86, ang(s) - 6); p1 = pol(R_TOWER * 0.74, ang(s) + 1); p2 = pol(R_TOWER * 0.62, ang(s) - 4)
                c.d.line([p0, p1, p2], fill=(230, 235, 240), width=2)
            if broken:
                c.d.line([pol(R_TOWER * 0.45, ang(s) - 10), pol(R_TOWER * 0.8, ang(s) + 10)], fill=F.RED, width=3)
                c.d.line([pol(R_TOWER * 0.45, ang(s) + 10), pol(R_TOWER * 0.8, ang(s) - 10)], fill=F.RED, width=3)
            i = S.slice_at(st, s)
            if st['brace'][i]:                 # E9 Brace: a white bracket over the slice's outer edge, with end caps
                arc_line(c, R_TOWER + 3, a0 + 3, a1 - 3, BRACECOL, 5)
                for aa in (a0 + 3, a1 - 3): c.d.line([pol(R_TOWER - 6, aa), pol(R_TOWER + 6, aa)], fill=BRACECOL, width=4)
            if i in self.soak and not broken:   # E9 soak: orange inward chevrons under the slice's bar (pips past the block chip this slice)
                chevrons(c, R_TOWER - 22, ang(s), 2, SOAKCOL, size=6, gap=6)
            if delta and delta[s]:
                n = abs(delta[s]); xx, yy = pol(R_TOWER * 0.40, ang(s))
                pip_row(c, xx - (n - 1) * 4, yy + 6, n, F.RED if delta[s] < 0 else F.GRN, r=3, gap=8)
        # player HP: segments around the core
        c.d.ellipse((CX - 26, CY - 26, CX + 26, CY + 26), fill=(14, 16, 22), outline=F.GREY)
        hp = max(0, st['hp'])
        span = 360 / S.MAXHP
        for i in range(S.MAXHP):            # E11 run HP: green = left, red = lost this fight, grey = lost earlier in the netrun
            b0 = -90 + i * span + 1.5; b1 = -90 + (i + 1) * span - 1.5
            col = HPCOL if i < hp else (LOSTCOL if i < st['hp0'] else EMPTY)
            c.d.arc((CX - 22, CY - 22, CX + 22, CY + 22), b0, b1, fill=col, width=7)

    def draw_unit(self, c, st, d, u, fz, hl=False, dim=False):
        S, F = self.S, self.F
        col = KIND_COL[u['kind']]
        r0 = RING_IN[d] + 3; r1 = RING_IN[d] + RING_W - 3
        a0 = ang(u['s']) - 30 + 3; a1 = ang(u['s']) + 60 * (u['w'] - 1) + 30 - 3
        df = S.defense(st, u, d)
        annulus(c, r0, r1, a0, a1, fill=dark(col, 0.18 if dim else 0.36), outline=(255, 255, 255) if hl else col, width=3 if hl else 2)
        if df == 'sealed':            # hatched, with a padlock
            for k in range(int((a1 - a0) / 4)):
                aa = a0 + 2 + 4 * k
                c.d.line([pol(r0 + 2, aa), pol(r1 - 15, aa + 3)], fill=(205, 212, 225), width=1)
        if df == 'armor':             # steel rim with notches
            arc_line(c, r1 - 1, a0, a1, STEEL, 4); arc_line(c, r0 + 1, a0, a1, STEEL, 4)
            for k in range(u['w'] * 2 + 1):
                aa = a0 + (a1 - a0) * k / (u['w'] * 2)
                c.d.line([pol(r1 - 6, aa), pol(r1 + 2, aa)], fill=STEEL, width=3)
        if REPR['mode'] == 'm':
            # option M: the cell body is the HP gauge: lit charge fill from the leading end, lost HP drained to dark glass, a tick per HP pip
            span = (a1 - a0 - 2) / max(1, u['mx'])
            if u['hp'] < u['mx']: annulus(c, r0 + 2, r1 - 2, a0 + 1 + span * u['hp'], a1 - 1, fill=(16, 18, 26), outline=(16, 18, 26), width=1, steps=12)
            if u['hp']: annulus(c, r0 + 2, r1 - 2, a0 + 1, a0 + 1 + span * u['hp'], fill=tuple(min(255, int(v * 0.75 + 30)) for v in col), outline=CREAM, width=1, steps=12)
            for i in range(1, u['mx']):
                aa = a0 + 1 + span * i; c.d.line([pol(r1 - 2, aa), pol(r1 - 10, aa)], fill=(12, 13, 18), width=2)
            if df == 'sealed':
                for k in range(int((a1 - a0) / 4)):
                    aa = a0 + 2 + 4 * k; c.d.line([pol(r0 + 2, aa), pol(r1 - 2, aa + 3)], fill=(40, 44, 56), width=1)
        else:
            # option A: cream lit segments in a dark socket along the arc (outer band; cream, not the unit hue)
            annulus(c, r1 - 14, r1 - 4, a0 + 1, a1 - 1, fill=(12, 13, 18), outline=(12, 13, 18), width=1, steps=12)
            arc_segments(c, r1 - 13, r1 - 5, a0 + 2, a1 - 2, u['mx'], u['hp'], CREAM, gap=2.5, off=(46, 48, 58), fill_off=(22, 24, 30))
        # shield: a cyan bracket of pips over the segments
        if u.get('shmx'):
            sa0 = a0 + 2; sa1 = a1 - 2
            arc_line(c, r1 - 1, sa0, sa1, dark(SHCOL, 0.7), 2)
            c.d.line([pol(r1 - 1, sa0), pol(r1 - 9, sa0)], fill=SHCOL, width=2); c.d.line([pol(r1 - 1, sa1), pol(r1 - 9, sa1)], fill=SHCOL, width=2)
            span = (sa1 - sa0) / u['shmx']
            for i in range(u['shmx']):
                p = pol(r1 - 1, sa0 + span * (i + 0.5))
                if i < u['sh']: c.d.ellipse((p[0] - 4, p[1] - 4, p[0] + 4, p[1] + 4), fill=SHCOL, outline=SHCOL)
                else: c.d.ellipse((p[0] - 3, p[1] - 3, p[0] + 3, p[1] + 3), outline=dark(SHCOL, 0.6), width=1)
        # hit: chevrons on the inward edge, one set per covered sector
        hv = S.unit_hit(u)
        for s in S.covers(u):
            if REPR['mode'] == 'm':           # option M: thin strand tracers from the cell to its slice, one per hit pip
                r_end = (R_TOWER + 2) if d == 0 else (RING_IN[d - 1] + RING_W - 2)
                for i in range(hv):
                    aa = ang(s) - 8 + (i - (hv - 1) / 2) * 2.2
                    c.d.line([pol(r0 + 2, aa), pol(r_end, aa)], fill=HITCOL, width=1)
                    p = pol(r_end, aa); c.d.ellipse((p[0] - 1.5, p[1] - 1.5, p[0] + 1.5, p[1] + 1.5), fill=HITCOL)
                continue
            ng = min(hv, u['g']); nb = hv - ng
            if hv >= 2:                       # a stem only on stacks of 2 or more, pointing at the slice
                c.d.line([pol(r0 + 1, ang(s) - 8), pol(r0 + 6 + (nb - 1) * 7, ang(s) - 8)], fill=HITCOL, width=2) if nb >= 2 else None
            chevrons(c, r0 + 6, ang(s) - 8, nb, HITCOL)
            for i in range(ng):               # E10: grown chevrons = hollow pink chevrons at full strength, stacked outward of the base ones
                chevron_hollow(c, r0 + 6 + (nb + i) * 7, ang(s) - 8, GROWCOL)
        mid = (a0 + a1) / 2
        gx, gy = pol(r0 + 18, mid + (0 if u['w'] > 1 else 14))
        if df == 'sealed':                              # padlock + tag on the leading sector
            gx, gy = pol(r0 + 20, ang(u['s']) - 14)
            c.rect((gx - 10, gy - 13, gx + 10, gy + 9), fill=(14, 16, 22), width=0)
            padlock(c, gx, gy)
            tx, ty = pol(r0 + 20, ang(u['s']) + 12); c.rect((tx - 28, ty - 7, tx + 28, ty + 7), fill=(14, 16, 22), outline=(220, 225, 235), width=1, r=3)
            c.text((tx, ty), 'SEALED +2', 9, (220, 225, 235), True, 'mm')
        else: c.text((gx, gy), u['kind'][0], 10, col, True, 'mm')
        if S.warded(st, u):
            wx, wy = pol(r1 - 20, ang(S.adj_cell(st)[1]) + 16)
            c.d.polygon([(wx - 6, wy - 6), (wx + 6, wy - 6), (wx + 6, wy), (wx, wy + 7), (wx - 6, wy)], fill=(90, 80, 20), outline=F.YEL)
        # fate badge (no digits): green X = shot dead, red diamonds = HP it will cost you; small dots = turns until (none = this turn)
        bx, by = pol(r0 + 20, mid - (0 if u['w'] > 1 else 14))
        if fz[0] == 'dies':
            c.d.line([(bx - 5, by - 5), (bx + 5, by + 5)], fill=F.GRN, width=3); c.d.line([(bx - 5, by + 5), (bx + 5, by - 5)], fill=F.GRN, width=3)
            pip_row(c, bx + 10, by, fz[1], F.LIGHT, r=2, gap=5)
        elif fz[0] == 'lands':
            n = sum(h[3] for h in fz[2])
            if n: drops(c, bx - (min(n, 6) - 1) * 4, by, min(n, 6))
            else: c.d.line([(bx - 5, by), (bx - 1, by + 4), (bx + 6, by - 5)], fill=F.LIGHT, width=2)
            pip_row(c, bx - 2, by + 9, fz[1], F.LIGHT, r=2, gap=5)

    def draw_rings(self, c, st, focus=None, dim_ids=()):
        S, F = self.S, self.F
        labels = ['NOW', '+1', '+2']
        for d in range(S.NRING):
            annulus(c, RING_IN[d], RING_IN[d] + RING_W, -180, 180, fill=(30, 33, 44), outline=(52, 56, 70), width=1, steps=90)
            for s in range(S.SECT):
                a = ang(s) - 30
                c.d.line([pol(RING_IN[d], a), pol(RING_IN[d] + RING_W, a)], fill=(52, 56, 70), width=1)
        fates = S.fate(st)
        for d, r in enumerate(st['rings']):
            for u in r['units']:
                self.draw_unit(c, st, d, u, fates.get(u['id'], ('waits', None)), hl=focus == u['id'], dim=u['id'] in dim_ids)
            c.text(pol(ring_mid(d), -120), labels[d], 10, F.LIGHT, True, 'mm')
        for s in range(S.SECT):
            if st['fw'][s]:
                x, y = pol(RING_IN[0] - 6, ang(s)); c.rect((x - 11, y - 6, x + 11, y + 6), fill=(140, 60, 20), outline=F.YEL, width=1, r=2)
                pip_row(c, x - 4, y, st['fw'][s], F.YEL, r=3, gap=8)

    def draw_adjuster(self, c, st):
        S, F = self.S, self.F
        if not S.adj_alive(st): return
        d, s, a = S.adjuster(st); x, y = self.adj_xy(st)
        inr = d <= S.ADJ_RANGE; col = KIND_COL['Adjuster'] if inr else (130, 115, 50)
        armored = S.defense(st, a, d) == 'armor'
        # E10: the Adjuster is a body on its ring: a gold arc-segment straddling the ring's outer edge in its sector, its HP as segments along it
        rb0 = RING_IN[min(d, 2)] + RING_W - 9; rb1 = RING_IN[min(d, 2)] + RING_W + 11
        annulus(c, rb0, rb1, ang(s) - 24, ang(s) + 24, fill=dark(col, 0.5), outline=STEEL if armored else col, width=4 if armored else 2, steps=16)
        arc_segments(c, rb1 - 7, rb1 - 3, ang(s) - 21, ang(s) + 21, a['mx'], a['hp'], col, gap=1.2, off=(70, 64, 30))
        c.text(pol(rb0 + 6, ang(s)), 'A', 11, col, True, 'mm')
        arc_line(c, RING_IN[0] - 4, ang(s) - 28, ang(s) + 28, KIND_COL['Adjuster'], 3)
        if S.adj_phase(st['turn']) == 2:
            v = S.ADJ_HITS[st['nstrike'] % len(S.ADJ_HITS)]; px, py = pol(RING_IN[0] - 14, ang(st['sched'][st['nstrike']]) + 18)
            c.rect((px - 18, py - 7, px + 18, py + 7), fill=(60, 20, 20), outline=F.RED, width=1, r=3)
            drops(c, px - (v - 1) * 4, py, v)

    def draw_landing_rim(self, c, st):
        """E10: one bezel arc per landing unit (this END TURN, after our guns, with the current Brace / soak choices) spanning its landing sectors,
        in the unit's color; red diamonds on the arc = the HP that gets through to you in that sector (none = fully blocked; white = braced)"""
        S, F = self.S, self.F
        if S.status(st) or st['done']: return
        lg = S.preview(st, self.soak_opt(st))['log']
        by = {}
        for e in lg:
            if e[0] == 'hit': by.setdefault((e[14], e[2]), []).append(e)
        for (uid, kind), es in sorted(by.items(), key=lambda kv: (kv[0][0], kv[0][1])):
            col = KIND_COL.get(kind, F.RED); secs = [e[1] for e in es]
            rr = R_TOWER + 7 + (5 if uid == 0 else 0)
            for e in es:
                a = ang(e[1]); cc = BRACECOL if e[16] else col
                arc_line(c, rr, a - 29, a + 29, cc, 5)
                n = e[7]
                for k in range(min(n, 4)):
                    aa = a - (min(n, 4) - 1) * 4.5 + k * 9; p = pol(rr, aa)
                    c.d.polygon([(p[0], p[1] - 5), (p[0] + 4, p[1]), (p[0], p[1] + 5), (p[0] - 4, p[1])], fill=F.RED, outline=(255, 210, 210))
            for sx in secs:          # end caps where the run of landing sectors stops
                for side in (-1, 1):
                    if (sx + side) % S.SECT not in secs:
                        aa = ang(sx) + 29 * side; c.d.line([pol(rr - 5, aa), pol(rr + 5, aa)], fill=col, width=3)

    def draw_waves_left(self, c, st):
        """one arc past the rim per lineup wave still to enter (climax gold) and one pip per wave left"""
        S, F = self.S, self.F
        todo = list(range(st['nfut'], S.NWAVES))
        for j, wi in enumerate(todo):
            r = RIM + 9 + 7 * j; climax = wi == S.NWAVES - 1
            arc_line(c, r, -60, 240, F.YEL if climax else (150, 156, 170), 4 if climax else 2)
        n = S.waves_left(st)
        x, y = CX + RIM - 10, CY - RIM - 26
        c.rect((x - 66, y - 12, x + 66, y + 12), fill=(14, 16, 22), outline=F.GREY, width=1, r=6)
        c.text((x - 58, y), 'WAVES', 11, F.WHITE, True, 'lm')
        pip_row(c, x - 6, y, n, F.WHITE, r=4, gap=11, total=S.NWAVES)

    def draw_trigger_path(self, c, st, uid):
        S, F = self.S, self.F
        f = S.find_unit(st, uid)
        if not f: return []
        d0, _, u = f
        path = S.trigger_preview(st, uid); lab = None
        for e in path:
            if e[0] == 'refund':     # E10: the kill pays a refund: the pop sits on the kill's label
                if lab: refund_pop(c, lab[0] + 34, lab[1], S.REFUND, e[2], ghost=True)
                continue
            s = e[1]; a = ang(s)
            p0 = pol(ring_mid(d0) - 12, a)
            if e[0] == 'unit':
                p1 = pol(ring_mid(e[2]) + 10, a)
                c.arrow(p0, p1, F.YEL, w=4, head=12)
                lx, ly = pol((RING_IN[e[2]] + RING_W + RING_IN[d0]) / 2 - 2, a + 14)
                n = e[5]; dead = e[7] == 0; lab = (lx, ly)
                c.rect((lx - 26, ly - 8, lx + 26, ly + 8), fill=(14, 16, 22), outline=F.GRN if dead else F.YEL, width=1, r=3)
                if n: pip_row(c, lx - 18, ly, n, F.YEL, r=3, gap=8)
                else: c.d.line([(lx - 6, ly - 5), (lx + 6, ly + 5)], fill=STEEL, width=2)       # blocked (armor)
                if dead: c.d.line([(lx + 14, ly - 5), (lx + 22, ly + 5)], fill=F.GRN, width=2); c.d.line([(lx + 14, ly + 5), (lx + 22, ly - 5)], fill=F.GRN, width=2)
            else:
                p1 = pol(R_TOWER - 4, a)
                c.arrow(p0, p1, F.RED, w=4, head=12)
                lx, ly = pol(R_TOWER + 4, a + 17)
                c.rect((lx - 22, ly - 8, lx + 22, ly + 8), fill=(40, 14, 14), outline=F.RED, width=1, r=3)
                drops(c, lx - (e[3] - 1) * 4, ly, e[3])
        x, y = self.unit_xy(d0, u)
        c.d.ellipse((x - 16, y - 16, x + 16, y + 16), outline=F.YEL, width=3)
        return path

    def draw_strip(self, c, st):
        """the shared wave steps, now / +1 / +2, as clockwise chevrons (0 = a flat hold bar)"""
        S, F = self.S, self.F
        x0, y0 = STRIP['x'], STRIP['y']
        sch = S.schedule(self.view_state(st)); dial = 'set' in S.E12 and bool(S.set_choices(st))
        c.rect((x0, y0, x0 + 196, y0 + 92), fill=(30, 33, 44), outline=F.GREY, width=1, r=6)
        c.text((x0 + 8, y0 + 12), 'WAVE TURNS (all rings)', 11, F.WHITE, True, 'lm')
        for k, v in enumerate(sch):
            x = x0 + 40 + k * 60; tw = k == 0 and (st['twist'] or st.get('twr', (0, 0)) != (0, 0))
            setk = k == 1 and dial; changed = setk and self.end_opt(st) != self.soak_opt(st)
            c.rect((x - 24, y0 + 24, x + 24, y0 + 84), fill=(20, 52, 64) if changed else None, outline=SETCOL if setk else (F.YEL if tw else F.GREY), width=3 if setk else (2 if tw else 1), r=5)
            c.text((x, y0 + 34), ('SET +1' if setk else ('now' if k == 0 else f'+{k}')), 10, SETCOL if setk else F.LIGHT, True, 'mm')
            if setk:
                for dy in (-1, 1):       # dial notches above and below the box
                    c.d.polygon([(x - 6, y0 + 54 + dy * 34), (x + 6, y0 + 54 + dy * 34), (x, y0 + 54 + dy * 40)], fill=SETCOL)
            if v == 0: c.rect((x - 12, y0 + 56, x + 12, y0 + 61), fill=F.GREY, width=0)
            for i in range(abs(v)):
                cx = x - (abs(v) - 1) * 6 + i * 12; yy = y0 + 58; dx = 5 if v > 0 else -5
                c.d.line([(cx - dx, yy - 8), (cx + dx, yy), (cx - dx, yy + 8)], fill=F.YEL, width=3)
        if st.get('twr', (0, 0)) != (0, 0):
            d, x = st['twr']; c.text((x0 + 60, y0 + 100), f'ring +{d} twist', 10, F.YEL, True, 'mm')
            cx = x0 + 120; c.d.line([(cx - 5 * x, y0 + 92), (cx + 5 * x, y0 + 100), (cx - 5 * x, y0 + 108)], fill=F.YEL, width=3)
        if st.get('hold'): c.text((x0 + 150, y0 + 100), 'HOLD', 10, F.YEL, True, 'mm')

    def draw_set_ticks(self, c, st):
        """E12: where each ring +2 unit lands (at the end of the turn after next) with the dial's step: cyan ticks past the rim, one per sector,
        hollow while the dial shows the printed step, filled once you set it"""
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

    def draw_lineup(self, c, st):
        S, F = self.S, self.F
        x0, y0 = 940, 64
        c.text((x0, y0 + 6), f'LINEUP (win when the last wave has resolved)', 11, F.WHITE, True, 'lm')
        onb = {r['wave']: d for d, r in enumerate(st['rings']) if r['units'] and r['wave'] >= 0}
        for i, wave in enumerate(st['lineup']):
            y = y0 + 20 + i * 30; climax = i == S.NWAVES - 1
            if i in onb: state, col = f'ring {self.dname(onb[i])}', F.WHITE
            elif i < st['nfut']: state, col = 'resolved', (90, 96, 110)
            elif i == st['nfut']: state, col = 'enters next', F.LIGHT
            else: state, col = 'to come', F.LIGHT
            c.rect((x0, y, x0 + 330, y + 26), fill=(40, 34, 14) if climax else (30, 33, 44), outline=F.YEL if climax else (60, 64, 80), width=2 if climax else 1, r=4)
            c.text((x0 + 8, y + 13), 'W' if not climax else 'CLIMAX', 10, F.YEL if climax else col, True, 'lm')
            pip_row(c, x0 + (60 if climax else 22), y + 13, 0, col, r=0, gap=0)
            x = x0 + (60 if climax else 26)
            for k, w, s in wave:
                kc = KIND_COL[k] if state != 'resolved' else (80, 84, 96)
                for j in range(w):
                    c.rect((x + j * 13, y + 6, x + j * 13 + 11, y + 20), fill=dark(kc, 0.5), outline=STEEL if S.UNIT[k]['defense'] == 'armor' else kc, width=2 if S.UNIT[k]['defense'] == 'armor' else 1)
                if S.UNIT[k]['defense'] == 'sealed': padlock(c, x + w * 13 + 8, y + 15, s=5)
                elif S.UNIT[k]['defense'] == 'shield': c.d.line([(x, y + 4), (x + w * 13 - 2, y + 4)], fill=SHCOL, width=2)
                c.text((x + w * 13 + (16 if S.UNIT[k]['defense'] == 'sealed' else 3), y + 13), k[0], 10, kc, True, 'lm')
                x += w * 13 + 18
            c.text((x0 + 322, y + 13), state, 10, col, False, 'rm')

    def draw_stars(self, c, st):
        S, F = self.S, self.F
        x0, y0 = 940, 268
        c.text((x0, y0), 'STARS: win = 1 (own reward), +1 each challenge', 11, F.WHITE, True, 'lm')
        for i, ch in enumerate(st['challenges']):
            y = y0 + 16 + i * 28; state = S.challenge_state(st, ch)
            col = STATE_COL[state]
            c.rect((x0, y, x0 + 330, y + 24), fill=(30, 33, 44), outline=col, width=2, r=4)
            c.d.polygon([(x0 + 14, y + 4), (x0 + 17, y + 10), (x0 + 24, y + 11), (x0 + 19, y + 15), (x0 + 20, y + 22), (x0 + 14, y + 18), (x0 + 8, y + 22),
                         (x0 + 9, y + 15), (x0 + 4, y + 11), (x0 + 11, y + 10)], fill=col if state == 'met' else None, outline=col)
            c.text((x0 + 32, y + 12), f'{REWARD[ch]}: {S.CHALLENGES[ch][1]}', 10, F.WHITE, True, 'lm')
            xr = x0 + 236
            if ch == 'card': pip_row(c, xr, y + 12, min(st['interf'], S.STAR_CARD), F.YEL, r=3, gap=9, total=S.STAR_CARD)
            elif ch == 'clean': pip_row(c, xr, y + 12, max(0, st['hp0'] - st['hp']), F.RED, r=3, gap=9, total=max(4, st['hp0'] - st['hp']))
            elif ch == 'scrap': pip_row(c, xr, y + 12, sum(1 for sl in st['wheel'] if sl['hp'] <= 0), F.RED, r=3, gap=9, total=S.SECT)
            else: seg_bar(c, xr + 40, y + 12, st['adj']['mx'], max(0, S.adj_hp(st)), KIND_COL['Adjuster'], w=6, h=8, gap=1)

    def header(self, c, st, ghost_ref=()):
        S, F = self.S, self.F
        c.text((16, 18), f'SHIFTING WAVES E12   {NODE_NAME.get(st["node"], st["node"])}   seed {self.seed}   turn {st["turn"]}', 15, F.WHITE, True, 'lm')
        c.text((16, 40), 'RUN HP', 12, F.LIGHT, True, 'lm'); hp_strip(c, 70, 40, S.MAXHP, max(0, st['hp']), st['hp0'])
        x = 70 + S.MAXHP * 8 + 20
        c.text((x, 40), 'RAM', 12, F.LIGHT, True, 'lm'); xe = pip_row(c, x + 38, 40, st['ram'], F.CY, r=5, gap=13, total=max(st['ram'], S.turn_ram(st['turn'])))
        # E10 refund: each refund this turn pops beside the RAM pips (a RAM pip or the drawn card); a previewed refund is a ghost pop
        for k, (kind, card) in enumerate(list(st.get('refl', ())) + [(None, cd) for cd in ghost_ref]):
            refund_pop(c, xe + 10 + 30 * k, 40, S.REFUND, card, ghost=kind is None)
        x += 38 + 13 * 4 + 14 + 30 * (len(st.get('refl', ())) + len(ghost_ref))
        nr = S.adj_next_in_range(st) if S.adj_alive(st) else None
        if S.adj_alive(st):
            c.text((16, 62), 'Adjuster (optional boss): ' + ('IN RANGE now' if nr == 0 else 'out of range') + '; kill it = fight ends early', 11, F.YEL, False, 'lm')
        else: c.text((16, 62), 'Adjuster down', 11, F.GRN, True, 'lm')

    def slice_readout(self, c, st, i):
        """digits for one tower slice, on hover only"""
        S, F = self.S, self.F
        sl = st['wheel'][i]; sec = S.sector_of(st, i)
        lines = [f'{sl["t"]}  HP {sl["hp"]}/{sl["mx"]}' + ('  JAMMED' if sl['jam'] else ''), f'faces sector {sec}']
        land = S.landing(st, 0)[sec]
        if land: lines.append('lands now: ' + ', '.join(f'{k} {h}' for k, h in land))
        if st['brace'][i]: lines.append('BRACED: next landing blocked')
        if S.SOAK != 'off': lines.append('soaks (click to toggle)' if i in self.soak else 'HP takes the overflow (click: soak)')
        x, y = pol(R_TOWER + 30, ang(sec)); x = min(x + 10, 560); y = max(80, y - 30)
        c.rect((x, y, x + 196, y + 14 * len(lines) + 8), fill=(10, 12, 18), outline=F.LIGHT, width=1, r=4)
        for k, l in enumerate(lines): c.text((x + 6, y + 10 + 14 * k), l, 10, F.WHITE, False, 'lm')

    def hover_readout(self, c, st, uid):
        """the only digits on the board: a small readout next to the hovered unit"""
        S, F = self.S, self.F
        f = S.find_unit(st, uid)
        if not f: return
        d, s, u = f
        if uid == 0: lines = [f'Adjuster  HP {u["hp"]}/{u["mx"]}', 'armored' if S.defense(st, u, d) == 'armor' else 'plain']
        else:
            fz = S.fate(st).get(uid, ('waits', None))
            ft = {'dies': f'shot dead in {fz[1]}', 'lands': f'lands in {fz[1]}: {sum(h[3] for h in fz[2]) if fz[0] == "lands" else 0} HP', 'waits': 'waits'}[fz[0]]
            lines = [f'{u["kind"]} x{u["w"]}  {S.defense(st, u, d)}', f'HP {u["hp"]}/{u["mx"]}' + (f'  shield {u["sh"]}/{u["shmx"]}' if u['shmx'] else ''),
                     f'hit {S.unit_hit(u)} per slice' + (f' (+{u["g"]} grown)' if u['g'] else ''), ft]
        x, y = self.unit_xy(d, u) if uid else self.adj_xy(st)
        x = min(x + 30, 600); y = max(80, y - 50)
        c.rect((x, y, x + 150, y + 14 * len(lines) + 8), fill=(10, 12, 18), outline=F.LIGHT, width=1, r=4)
        for i, l in enumerate(lines): c.text((x + 6, y + 10 + 14 * i), l, 10, F.WHITE, False, 'lm')

    def render(self, hover=None, card=None, hyp=None, show_end=False, words=True):
        S, F = self.S, self.F
        st = self.st
        trig = hyp is not None and hyp[0] == 'Trigger'
        if hyp is not None and not trig: st, _ = self.hyp(hyp)
        c = F.Ctx(words, BOARD_W, BOARD_H)
        pv = S.preview(st, self.end_opt(st)) if (show_end or hyp is not None) and not self.over else None
        hpv = self.hyp(hyp)[1] if trig and not self.over else None
        gref = [e[2] for e in S.trigger_preview(self.st, hyp[1]) if e[0] == 'refund'] if trig and not self.over else []
        self.header(c, st, gref)
        self.draw_waves_left(c, st)
        delta = None
        if pv and show_end:
            delta = [pv['after']['wheel'][S.slice_at(st, s)]['hp'] - st['wheel'][S.slice_at(st, s)]['hp'] for s in range(S.SECT)]
        self.draw_tower(c, st, delta)
        focus = hyp[1] if trig else (None if isinstance(hover, tuple) else hover)
        self.draw_rings(c, st, focus=focus)
        self.draw_adjuster(c, st)
        self.draw_landing_rim(c, st)
        self.draw_set_ticks(c, st)
        if trig: self.draw_trigger_path(c, self.st, hyp[1])
        elif hover is not None and hover != 0 and not isinstance(hover, tuple):
            f = S.find_unit(st, hover)
            if f:
                d, s, u = f; vs = self.view_state(st); pts = S.hover_path(vs, d, s); fz = S.fate(vs).get(hover, ('waits', None))
                if fz[0] == 'dies': pts = pts[:fz[1] + 1]
                for (da, sa), (db, sb) in zip(pts, pts[1:]):
                    c.arrow(pol(ring_mid(da), ang(sa) + 30 * (u['w'] - 1)), pol(ring_mid(db), ang(sb) + 30 * (u['w'] - 1)), F.WHITE, w=3, head=10)
                if fz[0] == 'lands':
                    for sec, slt, hv, thp in fz[2]:
                        p = pol(R_TOWER - 26, ang(sec)); chevrons(c, R_TOWER - 34, ang(sec), min(hv, 4), F.WHITE, size=6, gap=6)
        if hover is not None and not self.over and not (isinstance(hover, tuple)): self.hover_readout(c, st, hover)
        if isinstance(hover, tuple) and not self.over: self.slice_readout(c, st, hover[1])
        self.draw_strip(c, st)
        self.draw_lineup(c, st)
        self.draw_stars(c, st)
        if card and hyp is None and not self.over:
            for x, y, v in self.target_points(card):
                c.d.ellipse((x - 17, y - 17, x + 17, y + 17), outline=(60, 240, 120), width=3)
        y = 400; x0 = 730
        if trig:
            c.text((x0, y), f'TRIGGER PREVIEW: {hyp[0]} on {S.find_unit(self.st, hyp[1])[2]["kind"]}', 12, F.YEL, True, 'lm')
            c.text((x0, y + 18), 'resolves NOW: yellow = pips off a unit, red = lands on the tower; the unit is consumed', 10, F.LIGHT, False, 'lm')
            if gref: c.text((x0 + 330, y), f'KILL REFUND: {"+1 RAM" if S.REFUND == "ram" else "draw " + ", ".join(x or "-" for x in gref)}', 11, REFCOL, True, 'lm')
            if hpv: c.text((x0, y + 38), 'then end turn:', 10, F.WHITE, True, 'lm'); self.preview_pips(c, x0, y + 56, hpv, self.hyp(hyp)[0])
        elif hyp is not None:
            c.text((x0, y), f'PREVIEW if you play: {hyp[0]}', 12, F.YEL, True, 'lm')
            if pv: c.text((x0, y + 18), 'then end turn:', 10, F.WHITE, True, 'lm'); self.preview_pips(c, x0, y + 36, pv, st)
        elif show_end and pv:
            c.text((x0, y), 'END-TURN PREVIEW (pips in the slices = slice HP change)', 12, F.YEL, True, 'lm')
            self.preview_pips(c, x0, y + 20, pv)
        elif card:
            c.text((x0, y), f'{card}: pick a green target (board or buttons)', 12, F.YEL, True, 'lm')
        else:
            c.text((x0, y), 'hover a unit: its path and a numeric readout; select Trigger: its path inward', 11, F.LIGHT, False, 'lm')
            c.text((x0, y + 16), 'click a tower slice: it soaks (orange chevrons) - pips past its block chip it instead of your HP', 10, SOAKCOL, False, 'lm')
            if 'set' in S.E12: c.text((x0, y + 32), 'click SET +1: next turn\'s step (0 / 1 / 2); cyan ticks = where ring +2 lands at the end of the turn after next', 10, SETCOL, False, 'lm')
        if not self.over and not st['done']:
            c.text((16, BOARD_H - 14), self.best_text(), 10, (120, 230, 160), True, 'lm')
        # legend (glyphs, not numbers)
        ly = 520
        for i, (k, col) in enumerate(KIND_COL.items()):
            c.rect((x0 + i * 88, ly, x0 + i * 88 + 14, ly + 12), fill=dark(col, 0.5), outline=col, width=1)
            c.text((x0 + i * 88 + 20, ly + 6), k, 10, col, True, 'lm')
        gy = ly + 30
        arc_segments_legend = [(('HP: cream segments along the arc' if REPR['mode'] == 'a' else 'HP: lit charge fill (dark glass = lost)'), CREAM), (('hit: red chevrons on the inward edge' if REPR['mode'] == 'a' else 'hit: red strands to the slice'), HITCOL),
                               ('shield: cyan bracket of pips (emptied first)', SHCOL), ('armor: steel rim (-1 per hit; gun shots do nothing)', STEEL)]
        for i, (t, col) in enumerate(arc_segments_legend):
            xx = x0 + (i % 2) * 270; yy = gy + (i // 2) * 18
            c.rect((xx, yy - 5, xx + 14, yy + 5), fill=col, width=0); c.text((xx + 20, yy), t, 9, F.LIGHT, False, 'lm')
        padlock(c, x0 + 7, gy + 40, s=5); c.text((x0 + 20, gy + 40), 'sealed (Ring on ring +2): immune, untargetable', 9, F.LIGHT, False, 'lm')
        c.text((x0 + 270, gy + 40), 'gold arc = Adjuster sector: units there are warded (-1 to gun shots / Strike)', 9, F.YEL, False, 'lm')
        c.text((x0, gy + 76), 'white bracket = braced slice (its next landing is blocked); orange chevrons = the slice soaks', 9, BRACECOL, False, 'lm')
        c.text((x0, gy + 94), 'rim arcs = lands now (red diamonds = HP through); hollow pink chevrons = growth; gold burst = kill refund', 9, REFCOL, False, 'lm')
        c.text((x0, gy + 58), 'badges: green X = shot dead, red diamonds = HP it costs you, small dots = turns until it happens', 9, F.LIGHT, False, 'lm')
        if self.run:                # E11 --netrun: the run strip over the lower legend rows
            c.rect((x0 - 6, gy - 10, BOARD_W - 4, BOARD_H - 2), fill=(24, 26, 34), width=0)
            run_strip(c, S, F, self.run, x0, gy + 14)
        if self.over:
            o = self.over
            c.rect((240, 200, 1040, 460), fill=(14, 16, 22), outline=F.YEL if o['kind'] == 'win' else F.RED, width=4, r=12)
            title = {'win': 'ADJUSTER DOWN - YOU WIN' if o['adj'] else 'LINEUP CLEARED - YOU WIN', 'lose': 'CORE BREACHED - YOU LOSE', 'cap': 'TURN CAP - YOU LOSE'}[o['kind']]
            c.text((640, 245), title, 28, F.YEL if o['kind'] == 'win' else F.RED, True, 'mm')
            for i in range(4):
                xx = 580 + i * 40; filled = i < o['stars']
                c.d.polygon([(xx, 280), (xx + 5, 292), (xx + 17, 293), (xx + 8, 301), (xx + 11, 314), (xx, 307), (xx - 11, 314), (xx - 8, 301), (xx - 17, 293), (xx - 5, 292)],
                            fill=F.YEL if filled else None, outline=F.YEL)
            c.text((560, 335), 'RUN HP carried', 14, F.WHITE, False, 'rm'); hp_strip(c, 575, 335, S.MAXHP, max(0, o['hp']), self.st['hp0'])
            for i, ch in enumerate(self.st['challenges']):
                stt = S.challenge_state(self.st, ch, True)
                c.text((640, 370 + 22 * i), f'{REWARD[ch]}: {S.CHALLENGES[ch][1]} - {stt.upper()}', 14, STATE_COL[stt], True, 'mm')
        return c.im


# ---------------------------------------------------------------- selftest (no window)
def selftest(S, F, quiet=False):
    total = 0; trig = 0; nsoak = [0, 0]; nbrace = 0; nref = 0; nbest = 0; nset = [0, 0]
    for seed in (1, 2, 3, 4, 5):
        g = Game(S, F, seed); rr = random.Random(seed); turns = 0
        while g.over is None:
            turns += 1
            ids = [u['id'] for d, u in S.board_units(g.st)]
            g.render(hover=ids[0] if ids else None)
            first = True
            plan = None
            want_soak = None
            if seed <= 2:            # seeds 1-2: the census greedy line (with its soak choice); 3-5: random legal plays, Trigger first, a random soak choice
                import census
                full = census.enumerate_outcomes(S.g, S.clone(g.st))[0][0]['plan']
                plan = [x for x in full if x[0] != 'end']; want_soak = S.split_opt(full[-1][1])[0]
            for _ in range(5):
                acts = g.acts()
                if not acts: break
                if plan is not None:
                    if not plan: break
                    a = plan.pop(0)
                else:
                    tr = [a for a in acts if a[0] == 'Trigger']
                    a = tr[0] if tr else rr.choice(acts)
                if first:
                    first = False
                    k0 = S.key(g.st); h_state, h_pv = g.hyp(a)
                    assert S.key(g.st) == k0, 'hyp mutated the live state'
                    g.render(card=a[0]); g.render(hyp=a)
                    g.play(a)
                    assert S.key(h_state) == S.key(g.st), 'hypothetical != real play'
                    assert g.undo() and S.key(g.st) == k0, 'undo did not restore'
                    assert not g.undo()
                if a[0] == 'Trigger':
                    trig += 1; nref += sum(1 for e in S.trigger_preview(g.st, a[1]) if e[0] == 'refund')
                if a[0] == 'Brace': nbrace += 1
                g.play(a)
                if g.S.status(g.st): break
            opts = S.end_options(g.st)
            if not S.status(g.st):                  # E10: the BEST label is the least-HP line (no line takes fewer HP), first by the HP-first score
                bo, nb_, _ = g.best_line()
                import census
                outs = census.enumerate_outcomes(S.g, S.clone(g.st))[0]
                assert bo['taken'] == min(x['taken'] for x in outs), 'BEST line is not the least-HP line'
                assert S.split_opt(bo['plan'][-1][1])[1] is None, 'BEST label shows a set option'
                nbest += 1
            o = want_soak if seed <= 2 else rr.choice(opts)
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
            so = o
            if S.split_opt(o)[0] is not None: nsoak[0] += 1
            for x in opts:                       # every soak option: preview == resolve
                s2 = S.clone(g.st); pv2 = S.preview(s2, x); S.end_turn(s2, x)
                assert (pv2['taken'], pv2['hp'], pv2['wheel'], pv2['log']) == (s2['taken'], s2['hp'], tuple((w['hp'], w['jam']) for w in s2['wheel']), s2['elog']), ('soak preview', x)
                nsoak[1] += 1
            pv = g.end_preview(); g.render(show_end=True); g.render(hover=('slice', 0))
            info = g.end_turn()
            assert info['preview_ok'], ('preview != resolved', seed, turns, g.mismatch)
            assert (info['dealt'], info['taken']) == (pv['dealt'], pv['taken'])
            assert not g.mismatch, g.mismatch
            assert turns <= S.TURN_CAP + 2, 'fight does not end'
        g.render()
        if not quiet:
            o = g.over
            print(f'seed {seed}: {o["kind"]} in {turns} turns, HP {o["hp"]} (lost {o["lost"]} this fight), stars {o["stars"]}; preview==resolve every turn and every Trigger path')
        total += turns
    print(f'selftest PASS ({total} turns, {trig} Triggers checked path == resolve ({nref} kill refunds previewed), {nbest} BEST labels = least-HP line, {nbrace} Braces, {nsoak[0]} turns ended with a soak choice, '
          f'{nsoak[1]} END TURN options checked preview == resolve, {nset[0]} turns ended with the SET dial ({nset[1]} with ring +2 landing ticks drawn))')
    return True


# ---------------------------------------------------------------- Tk window
def run_window(S, F, rules_path, seed):
    import tkinter as tk
    from tkinter import ttk
    from PIL import ImageTk

    g = Game(S, F, seed)
    root = tk.Tk(); root.title(f'Shifting Waves E11 - playable prototype, seed {g.seed}')
    canvas = tk.Canvas(root, width=BOARD_W, height=BOARD_H, bg='#181a22', highlightthickness=0)
    canvas.grid(row=0, column=0, columnspan=2)
    bottom = tk.Frame(root); bottom.grid(row=1, column=0, sticky='nw')
    side = tk.Frame(root); side.grid(row=1, column=1, sticky='ne')
    hand_fr = tk.Frame(bottom); hand_fr.pack(anchor='w', padx=6, pady=(6, 2))
    tgt_title = tk.Label(bottom, text='', anchor='w', font=('Arial', 10, 'bold')); tgt_title.pack(anchor='w', padx=6)
    tgt_fr = tk.Frame(bottom); tgt_fr.pack(anchor='w', padx=6)
    ctl_fr = tk.Frame(bottom); ctl_fr.pack(anchor='w', padx=6, pady=6)
    nb = ttk.Notebook(side); nb.pack(padx=6, pady=6)
    txt = tk.Text(nb, width=70, height=14, wrap='word', font=('Consolas', 9), bg='#10121a', fg='#d8dce6')
    rules = tk.Text(nb, width=70, height=14, wrap='word', font=('Consolas', 9), bg='#10121a', fg='#d8dce6')
    nb.add(txt, text='Turn / log'); nb.add(rules, text='Rules')
    rules.insert('1.0', open(rules_path, encoding='utf-8').read().replace('**', '').replace('`', '')); rules.config(state='disabled')
    ui = dict(card=None, hover=None, hyp=None, img=None, cache={})
    btn = {}

    def set_text(s):
        txt.config(state='normal'); txt.delete('1.0', 'end'); txt.insert('1.0', s); txt.config(state='disabled')

    def info_text():
        st = g.st; L = []
        if g.over:
            o = g.over; L.append(f'FIGHT OVER: {o["kind"].upper()}  stars {o["stars"]}  RUN HP {max(0, o["hp"])}/{S.MAXHP}  (lost {o["lost"]} this fight)'); L.append('')
        else:
            L.append(f'Seed {g.seed}  Turn {st["turn"]}  RAM {st["ram"]}  RUN HP {st["hp"]}/{S.MAXHP}  Waves left {S.waves_left(st)}')
            if g.played: L.append('Played: ' + '; '.join(g.played))
            if ui['hyp'] is not None:
                a = ui['hyp']; hs, hpv = g.hyp(a)
                L.append(''); L.append(f'IF YOU PLAY {a[0]} {g.label(a)}:')
                if a[0] == 'Trigger':
                    for e in S.trigger_preview(st, a[1]):
                        if e[0] == 'refund': L.append(f'   kill refund ({e[1]}): ' + ('+1 RAM this turn' if S.REFUND == 'ram' else f'draw {e[2]}')); continue
                        L.append(f'   sector {e[1]}: ' + (f'hits {e[4]} -{e[5]} (hp {e[6]} -> {e[7]})' if e[0] == 'unit' else f'lands {e[3]} on the tower'))
                L.append('  then end turn: ' + g.preview_summary(hpv, hs))
            else:
                pv = g.end_preview(); L.append(''); L.append('IF YOU END THE TURN NOW: ' + g.preview_summary(pv))
                L.append(g.best_text())
                for l in g.log_lines(pv['log']): L.append('   - ' + l)
        if g.last:
            la = g.last; L.append(''); L.append(f'LAST ENEMY PHASE (turn {la["turn"]}): dealt {la["dealt"]}, took {la["taken"]}' + ('' if la['preview_ok'] else '  !! PREVIEW MISMATCH'))
            for l in g.log_lines(la['log']): L.append('   - ' + l)
        return '\n'.join(L)

    def draw():
        k = (S.key(g.st), ui['hover'], ui['card'], ui['hyp'], g.stage, g.over is not None, tuple(sorted(g.soak)), g.setx)
        im = ui['cache'].get(k)
        if im is None:
            if len(ui['cache']) > 60: ui['cache'].clear()
            im = g.render(hover=ui['hover'], card=ui['card'], hyp=ui['hyp'], show_end=(g.stage == 'confirm')); ui['cache'][k] = im
        ui['img'] = ImageTk.PhotoImage(im); canvas.delete('all'); canvas.create_image(0, 0, anchor='nw', image=ui['img'])
        set_text(info_text())

    def refresh():
        for w in hand_fr.winfo_children(): w.destroy()
        playable = {a[0] for a in g.acts()}
        for c in g.hand_cards():
            col = '#f0a040' if c in S.WAVE_CARDS else '#40c8e0'
            b = tk.Button(hand_fr, text=f'{c}\n{S.COST[c]} RAM', width=12, height=3, bg=col if c in playable else '#888888',
                          relief='sunken' if ui['card'] == c else 'raised', state='normal' if (c in playable and not g.over) else 'disabled', command=lambda c=c: pick_card(c))
            b.pack(side='left', padx=3)
        for w in tgt_fr.winfo_children(): w.destroy()
        tgt_title.config(text='')
        if ui['card'] and not g.over:
            acts = g.card_actions(ui['card'])
            if not acts: ui['card'] = None
            else:
                tgt_title.config(text=f'{ui["card"]}: choose a target (hover = preview, click = play)')
                for i, a in enumerate(acts):
                    b = tk.Button(tgt_fr, text=g.label(a), anchor='w', font=('Arial', 9), command=lambda a=a: do_play(a))
                    b.grid(row=i // 3, column=i % 3, sticky='ew', padx=2, pady=1)
                    b.bind('<Enter>', lambda e, a=a: hover_play(a)); b.bind('<Leave>', lambda e: hover_play(None))
        btn['end'].config(text='CONFIRM END TURN' if g.stage == 'confirm' else 'End Turn', bg='#e05050' if g.stage == 'confirm' else '#dddddd', state='disabled' if g.over else 'normal')
        btn['undo'].config(state='normal' if g.can_undo() else 'disabled')
        draw()

    def pick_card(c):
        ui['card'] = None if ui['card'] == c else c; ui['hyp'] = None; g.stage = 'play'; refresh()

    def hover_play(a): ui['hyp'] = a; draw()

    def do_play(a):
        ui['hyp'] = None; ui['card'] = None; g.play(a); refresh()

    def on_end():
        if g.stage != 'confirm': g.stage = 'confirm'
        else: g.end_turn()
        ui['card'] = None; ui['hyp'] = None; refresh()

    def on_undo():
        if g.stage == 'confirm': g.stage = 'play'
        else: g.undo()
        ui['hyp'] = None; refresh()

    def on_new():
        g.new_fight(g.seed + 1); ui.update(card=None, hyp=None, hover=None); root.title(f'Shifting Waves E10 seed {g.seed}'); refresh()

    btn['end'] = tk.Button(ctl_fr, text='End Turn', width=18, height=2, command=on_end); btn['end'].pack(side='left', padx=3)
    btn['undo'] = tk.Button(ctl_fr, text='Undo (this turn)', width=14, height=2, command=on_undo); btn['undo'].pack(side='left', padx=3)
    btn['new'] = tk.Button(ctl_fr, text='New Fight (next seed)', width=18, height=2, command=on_new); btn['new'].pack(side='left', padx=3)

    def on_motion(e):
        if g.over: return
        si = g.slice_at_xy(e.x, e.y)
        if si is not None and ui['card'] is None:
            if ui['hover'] != ('slice', si): ui['hover'] = ('slice', si); draw()
            return
        h = g.unit_at(e.x, e.y)
        if ui['card'] == 'Trigger' and h and any(a == ('Trigger', h) for a in g.acts()):
            if ui['hyp'] != ('Trigger', h): ui['hyp'] = ('Trigger', h); draw()
            return
        if ui['card'] == 'Trigger' and ui['hyp'] is not None and h is None: ui['hyp'] = None; draw(); return
        if h != ui['hover'] and ui['hyp'] is None: ui['hover'] = h; draw()

    def on_click(e):
        if g.over: return
        bx = STRIP['x'] + 40 + 60
        if not ui['card'] and abs(e.x - bx) <= 24 and STRIP['y'] + 14 <= e.y <= STRIP['y'] + 94 and 'set' in S.E12:
            g.cycle_set(); ui['cache'].clear(); refresh(); return
        si = g.slice_at_xy(e.x, e.y)
        if si is not None and not ui['card'] and S.SOAK != 'off':
            g.toggle_soak(si); ui['cache'].clear(); refresh(); return
        if not ui['card']: return
        best = None
        for x, y, acts in g.target_points(ui['card']):
            d = math.hypot(e.x - x, e.y - y)
            if d <= 21 and (best is None or d < best[0]): best = (d, acts)
        if best and len(best[1]) == 1: do_play(best[1][0])

    canvas.bind('<Motion>', on_motion); canvas.bind('<Button-1>', on_click)
    root.bind('<Escape>', lambda e: (ui.update(card=None, hyp=None), setattr(g, 'stage', 'play'), refresh()))
    refresh(); root.mainloop()


def run_up_to(S, F, seed, upto):
    """E11 --netrun: play netrun `seed` greedy (the census line) through its first `upto` nodes; returns (hp, run dict for the strip, fight seed, node)"""
    import census
    nodes = S.run_nodes(); hp = S.MAXHP; hist = []
    for k, node in enumerate(nodes[:upto]):
        if node == 'REST':
            h = S.heal_amount(hp, 'rest'); hist.append((node, hp, hp, h)); hp += h; continue
        st = S.new(seed * 100 + k, hp, node); rng = random.Random(seed * 100 + k)
        while True:
            S.start_turn(st, rng); st = __import__('pickle').loads(census.enumerate_outcomes(S.g, S.clone(st))[0][0]['blob'])
            if S.status(st) or st['turn'] > S.TURN_CAP: break
        h = S.heal_amount(max(0, st['hp']), 'post') if S.status(st) == 'win' else 0
        hist.append((node, hp, st['hp'], h)); hp = st['hp'] + h
        if hp <= 0: break
    k = len(hist)
    while k < len(nodes) and nodes[k] == 'REST':
        h = S.heal_amount(hp, 'rest'); hist.append(('REST', hp, hp, h)); hp += h; k += 1
    return hp, dict(nodes=nodes, idx=k, hist=hist), seed * 100 + k, nodes[min(k, len(nodes) - 1)]


def make_shot(S, F, seed, path, netrun=False):
    """one board of seed `seed`: the first turn (>= 2) with Brace playable and a landing (else E8's Trigger turn), a Trigger path previewed when legal,
    a braced slice, a soaking slice and a hover readout"""
    if netrun: rhp, run, fseed, rnode = run_up_to(S, F, seed, 2 + seed % 3)
    for want_brace in (True, False):            # E9: prefer a turn with Brace playable and something landing, so the shot shows the bracket
        g = Game(S, F, seed) if not netrun else Game(S, F, fseed, rhp, rnode, run); hyp = None; found = False
        ring = any(k == 'Ring' for k, w, s in g.st['lineup'][-1])
        t_min = len(g.st['lineup']) - 1 if ring else 2          # a Ring climax: show the turn it sits sealed on ring +2
        for _ in range(len(g.st['lineup']) + 1):
            tr = [a for a in g.acts() if a[0] == 'Trigger']
            tr.sort(key=lambda a: (-sum(1 for e in S.trigger_preview(g.st, a[1]) if e[0] == 'refund'), -sum(1 for e in S.trigger_preview(g.st, a[1]) if e[0] == 'unit')))
            bok = any(a[0] == 'Brace' for a in g.acts()) and any(S.landing(g.st, 0))
            if g.st['turn'] >= (2 if want_brace else t_min) and (tr or ring or want_brace) and (bok or not want_brace):
                hyp = tr[0] if tr else None; found = True; break
            import census
            for a in [x for x in census.enumerate_outcomes(S.g, S.clone(g.st))[0][0]['plan'] if x[0] != 'end']: g.play(a)
            g.end_turn()
            if g.over: break
        if found and not g.over: break
    if g.over: g = Game(S, F, seed) if not netrun else Game(S, F, fseed, rhp, rnode, run)
    import census
    best = census.enumerate_outcomes(S.g, S.clone(g.st))[0][0]['plan']
    br = [a for a in best if a[0] == 'Brace']
    if br and br[0] in g.acts(): g.play(br[0])
    elif any(a[0] == 'Brace' for a in g.acts()):
        land = S.landing(g.st, 0); secs = [sx for sx in range(S.SECT) if land[sx]]
        if secs: g.play(('Brace', S.slice_at(g.st, secs[0])))
    o = S.split_opt(best[-1][1])[0] if not br else None
    g.soak = set() if o is None else (set(range(S.SECT)) if o == 'all' else set(o))
    if not g.soak and S.SOAK != 'off':          # show the soak glyph: mark one slice the landing reaches past its block
        r_ = S.soak_slices(g.st)
        if r_: g.soak = {r_[0]}
    if 'set' in S.E12 and S.set_choices(g.st) and os.environ.get('E_SHOTSET', '1') == '1': g.cycle_set()
    ids = [u['id'] for d, u in S.board_units(g.st) if not hyp or u['id'] != hyp[1]]
    ids = [i for i in ids if any(u['id'] == i for u in g.st['rings'][2]['units'])] + [i for i in ids if not any(u['id'] == i for u in g.st['rings'][2]['units'])]
    im = g.render(hover=ids[0] if ids else None, hyp=hyp)
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    im.save(path); print('wrote', path, 'seed', seed, 'turn', g.st['turn'], 'trigger preview', hyp)


if __name__ == '__main__':
    av = sys.argv[1:]
    def opt(name, default=None):
        return av[av.index(name) + 1] if name in av and av.index(name) + 1 < len(av) else default
    S, F, rp = load_rules(os.path.abspath(opt('--rules', HERE)))
    REPR['mode'] = opt('--repr', 'a')
    assert REPR['mode'] in ('a', 'm'), '--repr a|m'
    if '--selftest' in av: sys.exit(0 if selftest(S, F) else 1)
    seed = int(opt('--seed', '1'))
    if '--shot' in av: make_shot(S, F, seed, opt('--shot', os.path.join(HERE, 'shots', f'seed{seed}.png')), '--netrun' in av); sys.exit(0)
    run_window(S, F, rp, seed)
