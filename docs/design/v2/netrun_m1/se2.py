import json, glob, math, statistics as stt
TP = {}
for fn in glob.glob('t/pools/*.jsonl') + glob.glob('pools/m1.jsonl'):
    for l in open(fn):
        x = json.loads(l)
        if x['policy'] in ('greedy', 'look'): TP.setdefault((x['tag'], x['policy'], x['node']), {})[x['seed']] = x['lost']
def se(v): return stt.pstdev(v) / math.sqrt(len(v))
for tag, pol in [('m1','greedy'),('s2t2','greedy'),('s3t3','greedy'),('s4t4','greedy'),('v2t2','greedy'),('v3t3','greedy'),('v4t4','greedy'),('ls2t2','look'),('ls3t3','look'),('ls4t4','look'),('lv2t2','look'),('lv3t3','look'),('lv4t4','look')]:
    a = list(TP[(tag,pol,'N')].values()); b = list(TP[(tag,pol,'N-')].values())
    print(tag, pol, 'normal %.2f se %.2f (n %d/%d)' % (stt.mean(a)/3+2*stt.mean(b)/3, math.hypot(se(a)/3, 2*se(b)/3), len(a), len(b)))
