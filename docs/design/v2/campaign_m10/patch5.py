D = 'D:/rc_tmp/combat_concepts/D4_M7/'
def sub(fn, a, b, cnt=1):
    s = open(D + fn).read()
    assert s.count(a) == cnt, (fn, a[:60], s.count(a))
    s = s.replace(a, b); open(D + fn, 'w').write(s)
F = 'campaign.py'
sub(F, "BUGTAG1 = {0: 'm1', 1: 'gb1t1', 2: 'gb2t1'}      # T1 has measured Bug pools; T2 / T3 scale their pools by the measured Bug ratio\n",
    "BUGTAG1 = {0: 'm1', 1: 'gb1t1', 2: 'gb2t1'}      # T1 has measured Bug pools; T2 / T3 scale their pools by the measured Bug ratio\n"
    "# M7 (d): the new Trigger rule (ring +1 while the Adjuster is on the board) pools; N- (no Adjuster) is unchanged by the rule and keeps the old pool\n"
    "M7SPEC = {(1, 0): ('a1', 'm1'), (1, 1): ('agb1t1', 'gb1t1'), (1, 2): ('agb2t1', 'gb2t1'), (2, 0): ('av2t2', 'v2t2'), (3, 0): ('asv3B', 'sv3B'),\n"
    "          (3, 1): ('asv3B_b1', 'asv3B_b1'), (3, 2): ('asv3B_b2', 'asv3B_b2')}\n"
    "DGUARD = ('D', 'GUARD')\n\n\n"
    "def m7spec(tier, bug):\n"
    "    a, n = M7SPEC[(tier, bug)]\n"
    "    return {'N': a, 'N-': n, 'E': a, 'K': a + ':E', 'R': a}\n")
sub(F, "    def __init__(self, n, chip_p=0.0, chip_f=None, kchip_p=0.0): self.n = n; self.cache = {}; self.pl = {}; self.chip_p = chip_p; self.chip_f = chip_f or CHIP_F; self.kchip_p = kchip_p\n",
    "    def __init__(self, n, chip_p=0.0, chip_f=None, kchip_p=0.0, m7=False):\n        self.n = n; self.cache = {}; self.pl = {}; self.chip_p = chip_p; self.chip_f = chip_f or CHIP_F; self.kchip_p = kchip_p; self.m7 = m7\n")
sub(F, "            if tier == 1: self.pl[k] = C.pools_for('greedy', M.spec_for(BUGTAG1[bug]), M.ALL)\n",
    "            if self.m7 and (tier, bug) in M7SPEC: self.pl[k] = C.pools_for('greedy', m7spec(tier, bug), M.ALL)\n"
    "            elif self.m7:\n"
    "                base = C.pools_for('greedy', m7spec(tier, 0), M.ALL); f = CFG['BUG_RATIO'][tier][bug]\n"
    "                self.pl[k] = {sn: [x * f for x in v] for sn, v in base.items()}\n"
    "            elif tier == 1: self.pl[k] = C.pools_for('greedy', M.spec_for(BUGTAG1[bug]), M.ALL)\n")
sub(F, "    def cell(self, tier, heat, xe, bug, mode):\n        reg = 0 if heat < 50 else (1 if heat < 75 else 2)\n        k = (tier, reg, xe, bug, mode)\n",
    "    def cell(self, tier, heat, xe, bug, mode, chips0=0, ncard=0):\n        reg = 0 if heat < 50 else (1 if heat < 75 else 2)\n        k = (tier, reg, xe, bug, mode, chips0, ncard)\n")
sub(F, "            C.CHIP_P = self.chip_p; C.CHIP_F = self.chip_f[tier]; C.KCHIP_P = self.kchip_p\n", "            C.CHIP_P = self.chip_p; C.CHIP_F = self.chip_f[tier]; C.KCHIP_P = self.kchip_p; C.CHIPS0 = chips0; C.NCARD = ncard\n")
sub(F, "                C.REWARD.clear(); C.REWARD.update(r0); C.CHIP_P = 0.0; C.CHIP_F = 1.0; C.KCHIP_P = 0.0\n", "                C.REWARD.clear(); C.REWARD.update(r0); C.CHIP_P = 0.0; C.CHIP_F = 1.0; C.KCHIP_P = 0.0; C.CHIPS0 = 0; C.NCARD = 0\n")
sub(F, "    def draw(self, rng, tier, heat, xe, bug, mode): return rng.choice(self.cell(tier, heat, min(2, xe), min(2, bug), mode))\n",
    "    def draw(self, rng, tier, heat, xe, bug, mode, chips0=0, ncard=0): return rng.choice(self.cell(tier, heat, min(2, xe), min(2, bug), mode, chips0, ncard))\n")
sub(F, "        rec = self.bank.draw(self.rng, tier, self.hs.heat, self.extra, bug, self.mode); self.extra = 0\n",
    "        chips0 = min(2, max(0, op.rank - 1)) if self.lever.get('rank_sockets') else 0       # M7 (c): Rank 2 / 3 each open a Firmware socket = +1 shot chip\n"
    "        ncard = self.ncard_for()\n"
    "        rec = self.bank.draw(self.rng, tier, self.hs.heat, self.extra, bug, self.mode, chips0, ncard); self.extra = 0\n"
    "        for _ in range(rec.get('cards', 0)): self.city.camp_cards.append(self.card_kind()); self.ncards += 1\n")
sub(F, "        # completed\n        op.rank += 1\n",
    "        # completed\n        if not self.lever.get('rank_top') or tier >= op.rank + 1: op.rank += 1       # M7 (c): Rank counts only a clear at the operative's highest open tier (Rank r opens T(r+1))\n        else: self.rank_low += 1\n")
sub(F, "self.rank_wait = 0; self.first_clean = None\n", "self.rank_wait = 0; self.first_clean = None\n        self.ncards = 0; self.rank_low = 0\n")
sub(F, "    def release(self):\n",
    "    def ncard_for(self):\n"
    "        \"\"\"M7 (a): how many of this run's chip offers (Elite / layer-4 Rack wins) the player takes as a typed defense card.\n"
    "        'chip' = never; 'card' = always; 'mix' = a card while the standing defense deck holds fewer than 3 D GUARDs (the one GUARD the offer has)\"\"\"\n"
    "        p = self.lever.get('pick', 'chip')\n"
    "        if p == 'card': return 9\n"
    "        if p == 'mix': return max(0, self.lever.get('mix_n', 3) - self.city.count(DGUARD))\n"
    "        return 0\n\n"
    "    def card_kind(self):\n"
    "        \"\"\"the typed card taken: lever card_kind 'D' / 'N' / 'E', or 'auto' = D GUARD below 3, else the rarer of N JAM / E SHIFT (ties JAM)\"\"\"\n"
    "        k = self.lever.get('card_kind', 'auto'); c = self.city\n"
    "        if k == 'D': return DGUARD\n"
    "        if k == 'N': return ('N', 'JAM')\n"
    "        if k == 'E': return ('E', 'SHIFT')\n"
    "        if c.count(DGUARD) < 3: return DGUARD\n"
    "        return ('N', 'JAM') if c.count(('N', 'JAM')) <= c.count(('E', 'SHIFT')) else ('E', 'SHIFT')\n\n"
    "    def release(self):\n")
sub(F, "peak_inf=max(self.inf_log or [0]), owned=sum(1 for v in self.city.owned.values() if v != 'TAKEN'))",
    "peak_inf=max(self.inf_log or [0]), owned=sum(1 for v in self.city.owned.values() if v != 'TAKEN'), ncards=self.ncards, rank_low=self.rank_low, inf_end=self.city.infected)")
print('ok')
