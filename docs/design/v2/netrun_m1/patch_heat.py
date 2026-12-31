s = open('m1_heat.py', encoding='utf-8').read()
s = s.replace("    def draw(self, rng, heat, extra_elites):\n        return rng.choice(", "    def draw(self, rng, heat, extra_elites, tier=1):\n        return rng.choice(")
s = s.replace("rec = bank.draw(rng, heat, extra_elites); extra_elites = 0", "rec = bank.draw(rng, heat, extra_elites, t); extra_elites = 0")
open('m1_heat.py', 'w', encoding='utf-8').write(s); print('ok')
