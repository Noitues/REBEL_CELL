import json,glob,collections
W=['MOMENTUM','DEADLINE','AMPLIFIER','CARRIER','INCUBATE']
T=collections.defaultdict(dict)
for f in glob.glob('P.?.txt'):
    for l in open(f):
        r=json.loads(l); T[(r['seed'],r['cls'],r['lv'])][r['arm']]=r
def se(d):
    cl=collections.defaultdict(list)
    for s,x in d: cl[s].append(x)
    n=len(d); m=sum(x for _,x in d)/n
    return 100*m,100*(sum((sum(c)-m*len(c))**2 for c in cl.values()))**.5/n
for lv in [(1,),(2,),(3,),(1,2,3)]:
    A={k:v for k,v in T.items() if k[2] in lv and 'base' in v}
    Sh={k:v for k,v in A.items() if v['base']['shops'] and len(v)==6}
    print('levels',lv,'streets',len(A),'won',round(100*sum(v['base']['won'] for v in A.values())/len(A)),'with a shop reached',len(Sh),'won there',round(100*sum(v['base']['won'] for v in Sh.values())/max(1,len(Sh))))
    ps=sorted(v['base']['shops'][0][0]+v['base']['shops'][0][1] for v in Sh.values()); print('  purse',[ps[int(len(ps)*q)] for q in (0,.1,.25,.5,.75,.9)])
    for loose in (0,1):
      for p in (18,12,9):
        can=lambda s: (s[1] if loose else s[0]+s[1])>=p
        ends=sum(any(can(s) and any(w in s[2] for w in W) for s in v['base']['shops']) for v in A.values())
        aff=sum(can(v['base']['shops'][0]) for v in Sh.values())
        ef=[(k[0],(sum(v[w]['won'] for w in W)/5-v['base']['won']) if can(v['base']['shops'][0]) else 0) for k,v in Sh.items()]
        one=' '.join('%s %+.0f'%(w[:4],se([(k[0],(v[w]['won']-v['base']['won']) if can(v['base']['shops'][0]) else 0) for k,v in Sh.items()])[0]) for w in W)
        print('  %s $%-2d can pay %3d%% | ends with one (natural) %4.1f%% | won on shop streets %+.1f ±%.1f | %s'%('this street only' if loose else 'whole purse     ',p,100*aff/len(Sh),100*ends/len(A),*se(ef),one))
