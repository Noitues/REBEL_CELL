"""S0: golden fixture exporter for the Godot port of Shifting Waves (game-v2).

Imports the adopted sim (docs/design/v2/waves_tadj/sim.py: E12 'trig2,set', Router climax 2 units / width 3, the M7 Trigger reach
E_TADJ, no Hold: the 13-card Breaker deck of GDD 2.7 / A.1, tier T1) and writes deterministic fixtures to tests/fixtures/waves_golden/.
Each fixture is one deterministic span (no RNG inside): {name, tags, pre, action, post, events}. Schema: FIXTURES.md (same folder).

Run by path:  python docs/design/v2/waves_port/export_goldens.py [--check]
--check runs the reach check only and writes nothing. Running twice gives byte-identical files.
"""
import os, sys, json, random, types, importlib.util

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..', '..', '..'))
SIM_PATH = os.path.normpath(os.path.join(HERE, '..', 'waves_tadj', 'sim.py'))
OUT_DIR = os.path.join(REPO, 'tests', 'fixtures', 'waves_golden')

# ---- the adopted knobs (every other E_* is cleared so the caller's environment cannot leak in) ----
for k in [k for k in os.environ if k.startswith('E_')]: del os.environ[k]
os.environ.update({
    'E_TIER': '1', 'E_E12': 'trig2,set', 'E_TADJ': '1', 'E_NODEN': '0,0,10,2,3,0',
    'E_DECK': 'Nudge,Nudge,Spin2,Spin2,Spin3,Strike,Shove,Pull,Twist,Firewall,Trigger,Trigger,Brace',
})
# the sim imports a census helper from a scratch folder for its planners; the exporter never uses it, so a stub keeps it self-contained
_census = types.ModuleType('census'); _census.GAMES = {}; _census.SLW = 0.0
sys.modules['census'] = _census
_spec = importlib.util.spec_from_file_location('waves_sim', SIM_PATH)
S = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(S)

# ---- sim name -> GDD name ----
KIND = {'Packet': 'packet', 'Worm': 'worm', 'Jammer': 'glitch', 'Payload': 'payload', 'Ring': 'halo', 'Adjuster': 'adjuster'}
CARD = {'Nudge': 'nudge', 'Spin2': 'spin2', 'Spin3': 'spin3', 'Strike': 'strike', 'Shove': 'shove', 'Pull': 'pull',
        'Twist': 'twist', 'Firewall': 'scorch', 'Trigger': 'trigger', 'Brace': 'brace'}
SLICE = {'BURST': 'burst', 'SHIELD': 'shield', 'TURRET': 'turret', 'REPAIR': 'repair'}
NODE = {'N': 'router', 'E': 'elite', 'R': 'rack', 'K': 'rack_l4'}
CHAL = {'scrap': 'broken_slices', 'card': 'trigger_hits', 'daemon': 'adjuster', 'clean': 'clean'}


def unit_dict(u):
    return {'id': u['id'], 'kind': KIND[u['kind']], 'width': u['w'], 'sector': u['s'], 'hp': u['hp'], 'max_hp': u['mx'],
            'barrier': u['sh'], 'barrier_max': u['shmx'], 'growth': u['g'], 'was_hit': bool(u['h'])}


def state_dict(st):
    """the sim state in the FIXTURES.md schema (GDD names; card piles sorted by GDD id)"""
    assert not st['hold'] and not st['stall'] and not st['oc'] and not st['twist'] and not st.get('twp') and not st.get('bank')
    return {
        'node': NODE[st['node']], 'has_adjuster': not st.get('noadj'), 'entry_growth': st['ngrow'],
        'run_hp': st['hp'], 'run_hp_start': st['hp0'], 'turn': st['turn'], 'ram': st['ram'],
        'hand': sorted(CARD[c] for c in st['hand']), 'draw_pile': sorted(CARD[c] for c in st['pile']),
        'discard': sorted(CARD[c] for c in st['discard']),
        'tower': [{'slice': SLICE[w['t']], 'hp': w['hp'], 'max_hp': w['mx'], 'glitched': w['jam']} for w in st['wheel']],
        'rotation': st['rot'],
        'rings': [{'wave': r['wave'], 'units': [unit_dict(u) for u in r['units']]} for r in st['rings']],
        'lineup': [[{'kind': KIND[k], 'width': w, 'sector': s} for k, w, s in wave] for wave in st['lineup']],
        'next_wave': st['nfut'], 'next_uid': st['uid'],
        'adjuster_sectors': list(st['sched']), 'steps': list(st['rsched']),
        'adjuster': {'hp': st['adj']['hp'], 'max_hp': st['adj']['mx']}, 'lash_count': st['nstrike'],
        'adjuster_pulled': bool(st['apull']),
        'twist_ring': st['twr'][0], 'twist_amount': st['twr'][1], 'twisted_ids': list(st['twl']),
        'brace': list(st['brace']), 'scorch': list(st['fw']), 'turn_rider': bool(st['rider']),
        'dealt': st['dealt'], 'taken': st['taken'], 'kills': st['kills'], 'raw': st['raw'],
        'trigger_hits': st['interf'], 'refunds': st['refn'], 'refund_kinds': [KIND[k] for k, _ in st.get('refl', [])],
        'challenges': [CHAL[c] for c in st['challenges']],
        'set_step': -1 if st.get('setx') is None else st['setx'], 'done': bool(st['done']),
    }


def event_dict(e):
    t = e[0]
    if t == 'fire':
        return {'type': 'fire', 'sector': e[1], 'slice': SLICE[e[2]], 'target': KIND[e[3]] if e[3] else '', 'pips': e[4],
                'ring': -1 if e[5] is None else e[5], 'target_id': -1 if e[6] is None else e[6]}
    if t == 'repair':
        return {'type': 'repair', 'sector': e[1], 'target_sector': e[2], 'pips': e[3]}
    if t == 'hit':
        assert e[1] == e[3]          # no decoy on the Breaker: the landing sector is the hit sector
        return {'type': 'land', 'sector': e[1], 'kind': KIND[e[2]], 'hit': e[4], 'rider_cut': e[5], 'blocked': e[6], 'to_hp': e[7],
                'wear': e[8], 'slice': SLICE[e[9]], 'slice_hp_before': e[10], 'slice_hp_after': e[11], 'thorn': e[12], 'rider': e[13],
                'unit_id': e[14], 'soaked': e[15], 'braced': bool(e[16])}
    if t == 'fw':
        return {'type': 'scorch', 'sector': e[1], 'kind': KIND[e[2]], 'pips': e[3], 'killed': bool(e[4])}
    if t == 'trig_unit':
        return {'type': 'trigger_unit', 'sector': e[1], 'ring': e[2], 'target_id': e[3], 'target': KIND[e[4]], 'pips': e[5],
                'hp_before': e[6], 'hp_after': e[7], 'barrier_before': e[8], 'barrier_after': e[9]}
    if t == 'trig_tower':
        return {'type': 'trigger_tower', 'sector': e[1], 'slice_index': e[2], 'hit': e[3], 'land': event_dict(e[4])}
    if t == 'trig_refund':
        return {'type': 'refund', 'kind': KIND[e[1]]}
    raise ValueError(t)


# ---- tags: what a fixture exercises (recorded by wrapping the sim's hit helper) ----
TAGS = set()
_hurt = S.hurt


def _hurt_tagged(st, d, u, n, src):
    wd = S.WARD if (src in ('gun', 'strike') and S.warded(st, u)) else 0
    df = S.defense(st, u, d); sh0 = u['sh']; hp0 = u['hp']
    r = _hurt(st, d, u, n, src)
    TAGS.add('src_' + src)
    if wd: TAGS.add('ward')
    if df == 'armor': TAGS.add('armor')
    if sh0 > u['sh']: TAGS.add('barrier')
    if hp0 > 0 >= u['hp']: TAGS.add('kill')
    if u['kind'] == 'Adjuster' and r > 0: TAGS.add('adjuster_hurt')
    return r


S.hurt = _hurt_tagged


def state_tags(st):
    t = set()
    if S.adj_alive(st):
        t.add('adjuster')
        if S.adj_in_range(st): t.add('adjuster_in_range')
        t.add('adjuster_phase%d' % S.adj_phase(st['turn']))
    elif st.get('noadj'): t.add('no_adjuster')
    if any(u['kind'] == 'Ring' for _, u in S.board_units(st)): t.add('halo')
    if any(w['jam'] for w in st['wheel']): t.add('glitched_slice')
    if any(w['hp'] <= 0 for w in st['wheel']): t.add('broken_slice')
    if any(st['fw']): t.add('scorch_marked')
    if any(st['brace']): t.add('braced_slice')
    if st['twr'] != (0, 0): t.add('twisted')
    if st['rider']: t.add('rider')
    if st['rot']: t.add('rotated')
    t.add('node_' + NODE[st['node']])
    return t


def event_tags(evs):
    t = set()
    for e in evs:
        if e['type'] == 'land' or e['type'] == 'trigger_tower':
            x = e if e['type'] == 'land' else e['land']
            if x['wear']: t.add('worm_wear')
            if x['kind'] == 'glitch' and not x['braced']: t.add('glitch_land')
            if x['kind'] == 'adjuster': t.add('lash')
            if x['kind'] == 'halo': t.add('halo_land')
            if x['braced']: t.add('brace_used')
            if x['rider']: t.add('rider_cut')
            if x['soaked']: t.add('soaked')
            if x['to_hp']: t.add('run_hp_lost')
            if x['slice'] == 'shield' and x['blocked'] >= 2: t.add('shield_block2')
            if x['slice_hp_before'] == 0: t.add('land_on_broken')
        if e['type'] == 'repair': t.add('repair')
        if e['type'] == 'scorch': t.add('scorch_burn')
        if e['type'] == 'fire' and e['target'] == '': t.add('fire_empty')
        if e['type'] == 'refund': t.add('refund')
        if e['type'] == 'trigger_unit': t.add('trigger_unit')
        if e['type'] == 'trigger_tower': t.add('trigger_tower')
    return t


def diff_tags(pre, post):
    t = set()
    g0 = {u['id']: u['g'] for _, u in S.board_units(pre)}
    if any(u['id'] in g0 and u['g'] > g0[u['id']] for _, u in S.board_units(post)): t.add('growth')
    if post['nfut'] > pre['nfut']: t.add('wave_enters')
    if S.adj_alive(pre) and not S.adj_alive(post): t.add('adjuster_kill')
    s = S.status(post)
    if s: t.add('end_' + s)
    return t


# ---- the scripted draw (begin_turn fixtures name the cards drawn; the reshuffle is the sim's own) ----
class Scripted:
    def __init__(self, rng): self.rng = rng; self.drawn = []; self.reshuffled = False
    def choice(self, pile):
        c = self.rng.choice(pile); self.drawn.append(c); return c


def begin_turn(st, rng):
    sc = Scripted(rng)
    pile_before = len(st['pile'])
    S.start_turn(st, sc)
    return sc.drawn, pile_before < S.HAND


def act_json(a):
    c, arg = a
    if isinstance(arg, tuple): arg = list(arg)
    return {'type': 'play', 'card': CARD[c], 'target': arg}


def end_json(opt):
    soak, setx = S.split_opt(opt)
    return {'type': 'end_turn', 'soak': [] if soak is None else (list(range(S.SECT)) if soak == 'all' else list(soak)),
            'set': -1 if setx is None else setx}


def pick_play(rr, st):
    acts = S.actions(st)
    if not acts: return None
    w = []
    for a in acts:
        c, arg = a
        if c == 'Trigger': w.append(4)
        elif c == 'Strike' and arg == 0: w.append(6)
        elif c in ('Brace', 'Firewall', 'Twist', 'Shove', 'Pull'): w.append(2)
        else: w.append(1)
    x = rr.random() * sum(w)
    for a, wi in zip(acts, w):
        if x < wi: return a
        x -= wi
    return acts[-1]


def candidates():
    """seeded fights on every node under a weighted random policy; every deterministic span becomes a candidate fixture"""
    out = []
    nodes = ['N', 'N-', 'E', 'R', 'K']
    for seed in range(1, 41):
        for node in nodes:
            st = S.new(seed, None, node); rng = random.Random(seed); rr = random.Random(seed * 31 + len(node) * 7 + ord(node[0]))
            for _ in range(S.TURN_CAP):
                if S.status(st): break
                pre = S.clone(st); TAGS.clear()
                drawn, low = begin_turn(st, rng)
                tg = {'begin_turn'} | state_tags(pre) | ({'reshuffle'} if low else set())
                out.append(('begin', node, seed, pre, {'type': 'begin_turn', 'draws': sorted(CARD[c] for c in drawn)}, S.clone(st), [], tg))
                if seed % 4 == 0 and S.adj_in_range(st) and st['adj']['hp'] > 2:
                    st['adj']['hp'] = 2          # hand-built: a worn Adjuster, so the kill paths (guns, Strike, the lash phase) get fixtures
                for _p in range(rr.randrange(0, 6)):
                    a = pick_play(rr, st)
                    if a is None: break
                    pre = S.clone(st); n0 = len(st['tlog']); TAGS.clear()
                    S.apply(st, a)
                    evs = [event_dict(e) for e in st['tlog'][n0:]]
                    tg = {'play', 'card_' + CARD[a[0]]} | state_tags(pre) | set(TAGS) | event_tags(evs) | diff_tags(pre, st)
                    if a[0] == 'Trigger' and S.find_unit(pre, a[1])[0] == 1: tg.add('trigger_ring1')
                    if a[0] in ('Nudge', 'Spin2', 'Spin3'): tg.add('turn_%d' % a[1])
                    out.append(('play', node, seed, pre, act_json(a), S.clone(st), evs, tg))
                    if S.status(st): break
                if S.status(st): break
                opts = S.end_options(st)
                for j, o in enumerate(opts):
                    s2 = S.clone(st); TAGS.clear(); S.end_turn(s2, o)
                    evs = [event_dict(e) for e in s2['elog']]
                    aj = end_json(o)
                    tg = {'end_turn', 'step%d' % st['rsched'][st['turn'] - 1]} | state_tags(st) | set(TAGS) | event_tags(evs) | diff_tags(st, s2)
                    if aj['soak']: tg.add('soak_option')
                    if aj['set'] >= 0: tg.add('set%d' % aj['set'])
                    out.append(('end', node, seed, S.clone(st), aj, s2, evs, tg))
                o = opts[rr.randrange(len(opts))]
                S.end_turn(st, o)
    return out


QUOTA = {'end': 160, 'play': 110, 'begin': 30}
MIN_PER_TAG = 4


def select(cands):
    """deterministic pick: every tag seen in a kind gets MIN_PER_TAG fixtures of that kind, then an even spread up to the kind's quota"""
    chosen = []
    for kind, quota in QUOTA.items():
        pool = [c for c in cands if c[0] == kind]
        tags = sorted(set(t for c in pool for t in c[7]))
        sel = []; seen = set()
        for t in tags:
            have = sum(1 for i in sel if t in pool[i][7])
            for i, c in enumerate(pool):
                if have >= MIN_PER_TAG: break
                if i not in seen and t in c[7]: sel.append(i); seen.add(i); have += 1
        rest = [i for i in range(len(pool)) if i not in seen]
        need = max(0, quota - len(sel))
        if need and rest:
            stride = len(rest) / need
            sel += [rest[int(k * stride)] for k in range(min(need, len(rest)))]
        chosen += [pool[i] for i in sorted(sel)]
    return chosen


def reach_check():
    """M7 Trigger reach (the sim's E12 selftest asserts the pre-M7 ring +2-only rule, so the adopted reach is checked here):
    a Trigger targets ring +1 exactly when the Adjuster is alive in an Adjuster fight; ring +2 always; never the Halo."""
    bad = 0; n1 = 0
    for seed in range(1, 31):
        for node in ('N', 'N-', 'E', 'R'):
            st = S.new(seed, None, node); rng = random.Random(seed); rr = random.Random(seed)
            for _ in range(S.TURN_CAP):
                if S.status(st): break
                S.start_turn(st, rng)
                st['hand'] = sorted(st['hand'] + ['Trigger']); st['ram'] = max(st['ram'], 1)
                rings = set(S.find_unit(st, a[1])[0] for a in S.actions(st) if a[0] == 'Trigger')
                live = S.adj_alive(st) and not st.get('noadj')
                if 1 in rings: n1 += 1
                if (1 in rings and not live) or 0 in rings: bad += 1
                if any(S.find_unit(st, a[1])[2]['kind'] == 'Ring' for a in S.actions(st) if a[0] == 'Trigger'): bad += 1
                st['hand'].remove('Trigger')
                S.end_turn(st, None)
    print('reach check: %d turns with a ring +1 Trigger target, problems %d' % (n1, bad))
    return bad == 0


def main():
    if not reach_check(): print('FAIL'); return 1
    if '--check' in sys.argv: return 0
    cands = candidates(); chosen = select(cands)
    os.makedirs(OUT_DIR, exist_ok=True)
    for f in os.listdir(OUT_DIR):
        if f.endswith('.json'): os.remove(os.path.join(OUT_DIR, f))
    counts = {}
    for i, (kind, node, seed, pre, act, post, evs, tg) in enumerate(chosen):
        name = '%03d_%s_%s_s%d_t%d' % (i, kind, NODE[node.rstrip('-')] + ('_noadj' if node.endswith('-') else ''), seed, pre['turn'])
        obj = {'name': name, 'tags': sorted(tg), 'pre': state_dict(pre), 'action': act, 'post': state_dict(post), 'events': evs}
        with open(os.path.join(OUT_DIR, name + '.json'), 'w', newline='\n', encoding='utf-8') as fh:
            fh.write(json.dumps(obj, sort_keys=True, separators=(',', ':')) + '\n')
        for t in tg: counts[t] = counts.get(t, 0) + 1
    print('candidates %d, written %d (%s)' % (len(cands), len(chosen), ', '.join('%s %d' % (k, sum(1 for c in chosen if c[0] == k)) for k in QUOTA)))
    print('tags: ' + ', '.join('%s %d' % (k, counts[k]) for k in sorted(counts)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
