import json
for t,p,n in [('fx','look','R'),('fx','look','E'),('fx','look','N-'),('gap_ch','look','N')]:
    s=sorted(json.loads(l)['seed'] for l in open('pools/%s.jsonl'%t) if json.loads(l)['policy']==p and json.loads(l)['node']==n)
    print(t,p,n,s[0],s[-1],len(s),len(set(s)))
