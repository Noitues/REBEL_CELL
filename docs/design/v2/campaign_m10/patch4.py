D = 'D:/rc_tmp/combat_concepts/D4_M7/'
def sub(fn, a, b, cnt=1):
    s = open(D + fn).read()
    assert s.count(a) == cnt, (fn, a[:60], s.count(a))
    s = s.replace(a, b); open(D + fn, 'w').write(s)
# (b) a home hit adds no INFECTED (lever home_noinf); the defender's cost drops the INFECTED weight on home hits too
sub('raid.py', "def cost(owned, home, lines, sentries, ghost, dmg, heat_add, kit_used, f2=False, w_down=W_DOWN):", "def cost(owned, home, lines, sentries, ghost, dmg, heat_add, kit_used, f2=False, w_down=W_DOWN, noinf=False):")
sub('raid.py', "W_INF * (len(nt) + hh)", "W_INF * (len(nt) + (0 if noinf else hh))")
sub('raid.py', "v = sum(cost(self.owned, self.home, self.lines_for(opt, known, cands, a, None), opt[0], opt[2], dmg, h, 1 if opt[2] else 0, f2, wd) for a in range(3)) / 3",
    "v = sum(cost(self.owned, self.home, self.lines_for(opt, known, cands, a, None), opt[0], opt[2], dmg, h, 1 if opt[2] else 0, f2, wd, bool(self.lever.get('home_noinf'))) for a in range(3)) / 3")
sub('raid.py', "        self.home -= hd; self.infected += hh\n", "        self.home -= hd\n        if not lever.get('home_noinf'): self.infected += hh      # M7 (b): a home hit costs integrity only\n")
# (a) typed defense cards won at an Elite / layer-4 Rack stay in the defense deck for the campaign
sub('raid.py', "        self.lost_since = 0; self.nraid = 0; self.stations = 0\n", "        self.lost_since = 0; self.nraid = 0; self.stations = 0; self.camp_cards = []      # M7: typed defense cards won at Elites / layer-4 Racks (kept for the campaign)\n")
sub('raid.py', "    def healthy(self): return len(START_DECK) + len(self.home_assets) + len(self.assets) + self.doses + self.stations",
    "    def healthy(self): return len(START_DECK) + len(self.home_assets) + len(self.assets) + self.doses + self.stations + len(self.camp_cards)\n\n    def count(self, card):\n        \"\"\"copies of a card in the standing defense deck (start deck, home and Site assets, campaign cards; not the station card)\"\"\"\n        return sum(1 for c in list(START_DECK) + list(self.home_assets) + list(self.assets.values()) + list(self.camp_cards) if c == card)")
sub('raid.py', "        d = list(START_DECK) + list(self.home_assets) + [self.assets[s] for s in sorted(self.assets)] + [STATION_CARD] * self.stations\n",
    "        d = list(START_DECK) + list(self.home_assets) + [self.assets[s] for s in sorted(self.assets)] + list(self.camp_cards) + [STATION_CARD] * self.stations\n")
print('ok')
