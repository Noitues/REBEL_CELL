"""S6 goldens: drives docs/design/v2/campaign_m9/raid.py (the M9 raid model with the adopted levers) and writes the fixtures the
Godot parity test replays, to tests/fixtures/tide_v2_golden/.

Run by path:  python docs/design/v2/raid_port/export_raid_goldens.py

Files written:
  raid_cases.json   150 raids. Each case: the pre-state (owned Sites, Heat, HOME, the defense deck as Godot cards, the ghost kit,
                    node effects), the raid index, the drawn lines (known / candidates / hunter) and the hand, the greedy
                    defender's plan and response, the post-state and the events (fell Sites, SPREAD, hits, gates, tier, clean,
                    CITY LOST). The draws and the plan are FED to the Godot rules (the sim's random streams differ from
                    RngService), so only the rules are compared, never RNG output.
  cadence_cases.json 120 Heat sequences through m2_heat.HeatState (R 13, backstop 5, re-arm 10): per netrun the positive gains,
                    the trigger the sim reports, the Heat; between netruns an optional COOL; after a trigger the raid's Heat
                    change (it never flags a level).
  graph.json        the Solace Grid of the model in the golden graph form (SolaceTideBoard.from_dict).

Adopted levers (docs/GDD.md 7, DECISIONS 2026-10-29 "round 7's five changes measured and adopted"): F2 fall rule, clean = no Site
TAKEN and at most 1 newly DOWN, a home hit costs integrity only, at most 2 INFECTED dealt, no DEPLOY / JAM_B, home gate by type,
SPREAD spends DOSEs only, Firewall Relay fixed sentries, Proxy Relay. Home hit by band 8 / 15 / 20 / 36 / 44 (GDD 7.3; campaign_config).
Banked assets only (home slots): the sim also puts assets on Sites and loses them with the Site, the code banks them in the deck.
"""
import copy
import json
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..', '..'))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(ROOT, 'docs', 'design', 'v2', 'campaign_m9'))
import raid as RD                      # noqa: E402  (campaign_m9/raid.py)


def load_heat_state():
    """heat_m2/m2_heat.py imports the netrun banks (m1_core, external pools); only its HeatState class and constants are needed, so the
    source between 'MAJOR =' and 'class Bank' is executed on its own."""
    src = open(os.path.join(ROOT, 'docs', 'design', 'v2', 'heat_m2', 'm2_heat.py'), encoding='utf-8').read()
    a = src.index('MAJOR = (25, 50, 75, 100)')
    b = src.index('class Bank')
    ns = {}
    exec(compile(src[a:b], 'm2_heat.HeatState', 'exec'), ns)
    return type('H', (), dict(HeatState=ns['HeatState']))


H = load_heat_state()

OUT = os.path.join(ROOT, 'tests', 'fixtures', 'tide_v2_golden')
LEVER = dict(fall='F2', clean_rule='le2', clean_max_down=1, home_noinf=True, home_table=[8, 15, 20, 36, 44], inf_hand_cap=2,
             no_deploy_jamb=True, home_gate='type', spread_dose_only=True, fr_sentry=True, safe_hand=True, proxy=True,
             deal_next=True)
N_RAIDS = 150
N_CADENCE = 120


class Rec(RD.City):
    """City that records the draws and the plan of the raid it plays."""
    def draw_lines(self, rng, idx, heat):
        out = super().draw_lines(rng, idx, heat)
        self.rec_draw = out
        return out

    def plan(self, hand, known, cands, dmg):
        opt = super().plan(hand, known, cands, dmg)
        self.rec_hand = list(hand)
        self.rec_opt = opt
        return opt


def line_json(ln):
    return dict(kind=ln.kind, cells=list(ln.cells), type=ln.type, home=ln.home)


def snapshot(c, heat):
    return dict(owned=dict(c.owned), home=c.home, kit=c.kit, doses=c.doses, infected=c.infected, stations=c.stations,
                home_assets=[list(x) for x in c.home_assets], camp_cards=[list(x) for x in c.camp_cards], fr=dict(c.fr),
                proxy=sorted(c.proxy), heat=heat)


def deck_json(c):
    """The Godot defense deck for the city: start deck s0..s7, banked assets, campaign cards, the station card, DOSE, INFECTED."""
    d = []
    for i, (t, v) in enumerate(RD.START_DECK): d.append(["s%d" % i, t, v])
    for i, (t, v) in enumerate(c.home_assets): d.append(["a%02d" % i, t, v])
    for i, (t, v) in enumerate(c.camp_cards): d.append(["k%02d" % i, t, v])
    for i in range(c.stations): d.append(["c_op%d" % i, c.station_card[0], c.station_card[1]])
    for i in range(c.doses): d.append(["x%d" % i, "-", "DOSE"])
    sites = sorted(s for s in c.owned) or ["t1_a"]
    for i in range(c.infected): d.append(["w%03d" % i, sites[i % len(sites)], "WOUND"])
    return d


def verb_of(v): return "WOUND" if v == "INFECTED" else v


def map_hand(deck, hand):
    """sim hand tuples -> Godot card ids (each deck card at most once)"""
    used = set(); ids = []
    for t, v in hand:
        vv = verb_of(v)
        for cid, ct, cv in deck:
            if cid in used: continue
            if cv == vv and (vv in ('WOUND', 'DOSE') or ct == t):
                used.add(cid); ids.append(cid); break
        else:
            raise RuntimeError('hand card %s not in deck' % ((t, v),))
    return ids


def random_city(rng, idx):
    c = Rec(LEVER)
    sites = [s for s in RD.SITES]
    n_live = rng.choice([0, 1, 2, 3, 4, 6, 8, 12])
    for s in rng.sample(sites, min(n_live, len(sites))):
        c.owned[s] = rng.choices(['OK', 'DOWN'], weights=[5, 2])[0]
    for s in rng.sample(sites, rng.choice([0, 0, 1, 3])):
        if s not in c.owned: c.owned[s] = 'TAKEN'
    c.home = rng.choice([50, 50, 40, 30, 22, 12, 6, 3])
    c.kit = rng.choice([0, 1, 2, 2])
    c.doses = rng.choice([0, 0, 1, 2, 3])
    c.infected = rng.choice([0, 0, 1, 2, 3, 5, 8])
    c.stations = rng.choice([0, 0, 1])
    for _ in range(rng.choice([0, 1, 2])):
        c.home_assets.append(RD.ASSET_CARDS[rng.randrange(3)])
    for _ in range(rng.choice([0, 0, 1, 2, 3])):
        c.camp_cards.append(RD.ASSET_CARDS[rng.randrange(3)])
    ok = sorted(s for s, v in c.owned.items() if v == 'OK')
    for s in ok:
        if rng.random() < 0.15: c.fr[s] = RD.City.fr_type(s)
    for s in ok:
        if rng.random() < 0.08: c.proxy.add(s)
    c.lost_since = 0
    if rng.random() < 0.25:        # a card won since the last raid: in the deck and dealt first
        won = RD.ASSET_CARDS[rng.randrange(3)]
        c.camp_cards.append(won); c.next_hand = [won]
    return c


def make_case(rng, k):
    idx = rng.randint(2, 12)        # SPREAD and the fall rule run at the start of every raid after the first
    heat = rng.choice([0, 3, 10, 24, 25, 30, 49, 50, 60, 74, 75, 80, 99, 100])
    c = random_city(rng, idx)
    pre = snapshot(c, heat)
    deck = deck_json(c)
    # the sim's own RNG for the draws: a per-case seed
    sim_rng = random.Random(7000 + k)
    res = c.raid(sim_rng, idx, heat, LEVER)
    known, cands, a, hunter = c.rec_draw
    hand = c.rec_hand
    opt = c.rec_opt
    # candidates sorted by spoke letter, so that "ties take the first" is the sim's "ties take the lower spoke"
    order = sorted(range(3), key=lambda i: cands[i].spoke)
    cands_s = [cands[i] for i in order]
    a_s = order.index(a)
    # the hand ([type, verb]) and the sentries (site -> type of a GUARD card in the hand) are mapped to deck ids by the Godot test, on the
    # deck as it stands after the raid's start (the fall rule and SPREAD change the INFECTED and DOSE cards)
    hand_ids = [[t, verb_of(v)] for t, v in hand]
    sent = dict(sorted(opt[0].items()))
    resp = ['HOLD']
    if opt[1] == 'SHIFT':
        i, x2 = opt[3]
        bent = RD.bend(known[i], x2)
        resp = ['SHIFT', i, list(bent.cells)]
    elif opt[1] == 'JAM':
        resp = ['JAM']
    post = snapshot(c, None)
    heat_after = max(0, min(100, heat + res['heat'] - (5 if res['clean'] else 0)))
    post['heat'] = heat_after
    events = dict(tier=res['tier'], clean=res['clean'], clean_schematics=res['clean_sch'], breached=res['breached'], city_lost=res['city_lost'],
                  fell=sorted(res['fell']), taken=sorted(res['nt']), down=sorted(res['down']), home_hits=res['home_hits'], home_dmg=res['home_dmg'],
                  gates=sorted(res['gates']), spread=res['log']['spread'], doses_spent=res['log']['doses_spent'], ghost=res['ghost'],
                  heat_added=res['heat'], resp=res['resp'])
    return dict(
        id=k, raid_idx=idx,
        pre=dict(pre, deck=deck, purge_queued=(RD.band(heat) == 4)),
        draw=dict(known=[line_json(x) for x in known], cands=[line_json(x) for x in cands_s], real_a=a_s,
                  hunters=[line_json(hunter), line_json(hunter)], hunter_real=0),
        hand=hand_ids,
        plan=dict(sentries=sent, ghost=('HOME' if opt[2] else None), response=resp),
        post=dict(post, deck_infected=c.infected, deck_doses=c.doses),
        events=events)


def graph_json():
    sites = {}
    for s in RD.SITES:
        sites[s] = dict(tier=RD.TIER[s], links=sorted(RD.LINKS.get(s, [])), locked=[], exploit=(s in RD.EXPLOITS),
                        objective_heat=RD.OBJ_HEAT.get(s, 0))
    # edges listed under a Site that lead to the core or to a Site: keep as given; "core" is the boss node
    return dict(core='core', home_links=sorted(RD.LINKS['home']), sites=sites)


def cadence_cases(rng):
    out = []
    for k in range(N_CADENCE):
        hs = H.HeatState(13, 5)
        steps = []
        for _ in range(rng.randint(6, 18)):
            gains = [rng.choice([2, 2, 3, 5, 5, 8, 10]) for _ in range(rng.choice([0, 1, 1, 2, 3]))]
            if rng.random() < 0.12:
                before_cool = hs.heat
                hs._set(hs.heat - 10, False)
                steps.append(dict(kind='cool', amount=before_cool - hs.heat, heat=hs.heat))
            old = hs.heat
            why = hs.netrun(gains, 0, False)
            step = dict(kind='netrun', gains=gains, heat=hs.heat, trigger=why)
            if why:
                delta = rng.choice([-5, -5, 0, 2, 5, 7, 12])
                hs.raid(delta)
                step['raid_delta'] = delta
                step['heat_after_raid'] = hs.heat
            steps.append(step)
        out.append(dict(id=k, steps=steps))
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    rng = random.Random(20261029)
    cases = [make_case(rng, k) for k in range(N_RAIDS)]
    with open(os.path.join(OUT, 'raid_cases.json'), 'w') as f: json.dump(dict(lever=LEVER, cases=cases), f, indent=0, sort_keys=True)
    with open(os.path.join(OUT, 'cadence_cases.json'), 'w') as f: json.dump(dict(R=13, backstop=5, rearm=10, cases=cadence_cases(random.Random(77))), f, indent=0, sort_keys=True)
    with open(os.path.join(OUT, 'graph.json'), 'w') as f: json.dump(graph_json(), f, indent=0, sort_keys=True)
    tiers = {}
    gates = sum(1 for c in cases if c['events']['gates']); fell = sum(1 for c in cases if c['events']['fell'])
    clean = sum(1 for c in cases if c['events']['clean']); shifts = sum(1 for c in cases if c['plan']['response'][0] == 'SHIFT')
    for c in cases: tiers[c['events']['tier']] = tiers.get(c['events']['tier'], 0) + 1
    print('raid cases %d tiers %s gates %d fell %d clean %d shift %d' % (len(cases), tiers, gates, fell, clean, shifts))


if __name__ == '__main__':
    main()
