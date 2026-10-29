import sys; sys.path.insert(0,"D:/rc_tmp/gdd_v2/bloom_n1")
from bloom_n1 import *
paths=make_paths(4000); adj=adj_sets()
H=[100,105,110,120,130]; S=[5000,4750,4500,3750]
A=Cfg("proposed (a): cap",S,[400]*4,[210]*4,H,"cap",2); A.fixed=True; A.istep=200
# (b) adjacency, same base numbers, one entry step (400, unscaled) per adjacent infected Site, cap 2
B=Cfg("proposed (b): adjacent-only",S,[400]*4,[210]*4,H,"adj",2); B.fixed=True; B.istep=400
out=[]
out.append(table(CURRENT,paths,adj,"CURRENT (shipped numbers, offset = INFECTED x entry pace x Heat, uncapped)"))
out.append(table(A,paths,adj,"PROPOSED (a): flat entry 400 + 210/turn, Heat 100/105/110/120/130, start 5000/4750/4500/3750, offset 200 per INFECTED capped at 2 cards"))
out.append(table(B,paths,adj,"OPTION (b) on the same base: offset 400 per INFECTED Site adjacent to the run Site (cap 2); INFECTED clustered, random run Site"))
# adjacency stats
import collections
st=[]
for k in (2,4):
    c=collections.Counter(adj[k]); n=len(adj[k]); st.append(f"INFECTED {k}: adjacent count 0/1/2/3 = "+"/".join(f"{c[i]/n*100:.0f}%" for i in range(4)))
out.append("\n".join(st))
# typical-path closure
rows=["| Tier | band | closed % of start gap, typical path (0 inf) | min gap on typical path |","|---|---|---|---|"]
for cfg in (CURRENT,A):
    pass
for t,b in [(0,0),(1,2),(2,3),(3,3)]:
    for cfg in (CURRENT,A):
        mn,cl,s0=run_path(cfg,t,b,0,TYPICAL)
        rows.append(f"| T{t+1} | {HEAT_NAMES[b]} {cfg.name[:8]} | {cl/s0*100:.0f} | {mn:.0f} |")
out.append("\n".join(rows))
open("tables.md","w").write("\n\n".join(out))
