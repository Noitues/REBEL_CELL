"""N1 tasks 4 (per-tier table) and 5 (Heat lever): python report_tiers.py [NRUNS]  -> census.json keys t4, t5 (Adjuster regime 'third').
Tier pools = the fight-pool tags whose knobs equal sim.TIER_TABLE (the same knobs; fights.jsonl rows carry their env)."""
import sys, json, statistics as stt
sys.path.insert(0, 'D:/rc_tmp/combat_concepts/D4_N1')
import report as R, netrun2 as nr
TIERS = {1: dict(N=['base'], E=['base'], R=['base']), 2: dict(N=['c3w6'], E=['base'], R=['base']),
         3: dict(N=['c3w6wu3'], E=['c3w6wu3'], R=['c3w6wu3']), 4: dict(N=['T4', 'c3w6wu3w6'], E=['T4'], R=['T4'])}
LEVERS = {1: 'E11: normal climax 2 units / width 4 / no Ring; waves of 2 units / width 4; 4 waves',
          2: 'normal climax 3 units / width 6, no Ring (E_NODEN=0,0,10,3,6,0); Elite / Rack as T1',
          3: 'T2 + waves of 3 units / width 5 on every node (E_WU=3 E_WMAX=5)',
          4: 'T2 + waves of 3 units / full ring on every node (E_WU=3 E_WMAX=6)'}


def tier_pools(k, pol):
    """pool per sim node, merged over the tags listed (same knobs; a seed played twice gives the same fight)"""
    t = TIERS[k]; o = {}
    for sn, key in (('N', 'N'), ('N-', 'N'), ('E', 'E'), ('R', 'R')):
        d = {}
        for tag in t[key]: d.update(R.P.d.get((tag, pol, sn), {}))
        if d: o[sn] = [v for _, v in sorted(d.items())]
    return o


def normal(o):
    """mean HP lost per normal fight in the 'third' regime (1 in 3 Routers with the Adjuster) and the parts"""
    a = stt.mean(o['N']) if 'N' in o else None; b = stt.mean(o['N-']) if 'N-' in o else None
    mix = a / 3 + 2 * b / 3 if a is not None and b is not None else None
    return dict(N=round(a, 2) if a is not None else None, Nm=round(b, 2) if b is not None else None, mix=round(mix, 2) if mix is not None else None,
                mix_pct=round(100 * mix / nr.MAXHP, 1) if mix is not None else None, n=(len(o.get('N', [])), len(o.get('N-', []))))


if __name__ == '__main__':
    N = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    J = json.load(open(nr.HERE + '/census.json'))
    J['t4'] = {}
    for k in (1, 2, 3, 4):
        J['t4'][str(k)] = dict(levers=LEVERS[k])
        for pol in R.POLS:
            o = tier_pools(k, pol); d = normal(o)
            d['E'] = round(stt.mean(o['E']), 2) if 'E' in o else None; d['R'] = round(stt.mean(o['R']), 2) if 'R' in o else None
            d['nE'] = len(o.get('E', [])); d['nR'] = len(o.get('R', []))
            if all(x in o for x in ('N', 'N-', 'E', 'R')):
                s = R.summ(R.runs(None, pol, 'third', N, tier=k, pools=o)); d['run'] = {x: s[x] for x in ('survive', 'fights', 'rack4', 'reach_final', 'hp_final_in', 'hp_end')}
            J['t4'][str(k)][pol] = d
            print('T4', k, pol, d, flush=True)
    # task 5: Heat 50 / ICE 7 lever candidates at T1 (greedy target +15 % per normal fight), regime 'third' as the base
    J['t5'] = {}
    for pol in R.POLS:
        b = tier_pools(1, pol); base = normal(b)['mix']
        out = dict(base=base)
        # H1: the Adjuster runs every Router (regime 'all' over the same pools)
        a = stt.mean(b['N']); out['adj_all'] = dict(lost=round(a, 2), x=round(a / base, 3),
                                                   run=R.summ(R.runs('base', pol, 'all', N))['survive'], run_base=R.summ(R.runs('base', pol, 'third', N))['survive'])
        # H1b: the Adjuster in 2 of 3 Routers
        m2 = 2 * a / 3 + stt.mean(b['N-']) / 3; out['adj_two_thirds'] = dict(lost=round(m2, 2), x=round(m2 / base, 3))
        for tag, name in (('c3w5', 'climax +1 unit +1 width (E_HEATCLX=1)'), ('wu3', 'waves of 3 units / width 5'), ('cw5', 'climax width +1 (E_HEATCLW=1)'), ('pkt3', 'Packet hit +1'), ('st2', 'step mix 0,1,1,1,2,2')):
            o = {sn: R.P.get(tag, pol, sn) for sn in ('N', 'N-') if R.P.get(tag, pol, sn)}
            nn = normal(o)
            if nn['mix'] is not None: out[tag] = dict(name=name, lost=nn['mix'], x=round(nn['mix'] / base, 3), n=nn['n'])
            elif nn['Nm'] is not None: out[tag] = dict(name=name, lost_nm=nn['Nm'], x_nm=round(nn['Nm'] / normal(b)['Nm'], 3), n=nn['n'])
        out['two_by_tier'] = {}
        for k in (1, 2, 3, 4):
            o = tier_pools(k, pol)
            if 'N' in o and 'N-' in o:
                nb = normal(o)['mix']; n2 = 2 * stt.mean(o['N']) / 3 + stt.mean(o['N-']) / 3
                row = dict(base=nb, two=round(n2, 2), x=round(n2 / nb, 3))
                if all(x in o for x in ('E', 'R')):
                    row['run_base'] = R.summ(R.runs(None, pol, 'third', N, tier=k, pools=o))['survive']; row['run_two'] = R.summ(R.runs(None, pol, 'two', N, tier=k, pools=o))['survive']
                out['two_by_tier'][str(k)] = row
        J['t5'][pol] = out
        print('T5', pol, out, flush=True)
    json.dump(J, open(nr.HERE + '/census.json', 'w'), indent=1)
