D = 'D:/rc_tmp/combat_concepts/D4_M7/'
def sub(fn, a, b, cnt=1):
    s = open(D + fn).read()
    assert s.count(a) == cnt, (fn, a[:60], s.count(a))
    s = s.replace(a, b); open(D + fn, 'w').write(s)
F = 'campaign.py'
sub(F, "        if kind == 'idle': self.idles += 1; return self.close([], 0, False, True)\n        if kind == 'breach':",
    "        if kind == 'idle': self.idles += 1; return self.close([], 0, False, True)\n        if kind != 'breach': self.bugsum += bug; self.nbugrun += 1\n        if kind == 'breach':")
sub(F, "        self.ncards = 0; self.rank_low = 0\n", "        self.ncards = 0; self.rank_low = 0; self.bugsum = 0; self.nbugrun = 0\n")
sub(F, "ncards=self.ncards, rank_low=self.rank_low, inf_end=self.city.infected)", "ncards=self.ncards, rank_low=self.rank_low, inf_end=self.city.infected, bugsum=self.bugsum, nbugrun=self.nbugrun)")
print('ok')
