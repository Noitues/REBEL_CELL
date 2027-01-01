p = 'D:/rc_tmp/combat_concepts/D4_N1/netrun2.py'
s = open(p, encoding='utf-8').read()
a = """        self.d = {}; self.rows = {}
        for line in open(path):
            x = json.loads(line)
"""
b = """        self.d = {}; self.rows = {}; self.bad = 0
        for line in open(path):
            try: x = json.loads(line)
            except ValueError:            # two pool writers appended at once: that line (one or two fights) is dropped and counted
                self.bad += 1; continue
"""
assert s.count(a) == 1; s = s.replace(a, b); open(p, 'w', encoding='utf-8').write(s); print('ok')
