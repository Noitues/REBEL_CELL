import m1_core as C
pairs = [(('m1','greedy','N'),('ch','greedy','N')),(('m1','greedy','N-'),('ch','greedy','N-')),(('m1','greedy','E'),('ch_exall','greedy','E')),(('m1','greedy','R'),('ch_ex','greedy','R')),
         (('m1','novice','R'),('ch_ex','novice','R')),(('m1','novice','N'),('ch','novice','N')),(('m1','novice','E'),('ch_ex','novice','K')),
         (('fx','look','E'),('fx','look','E'))]
for a, b in pairs:
    A, B = C.P[a], C.P[b]; com = sorted(set(A) & set(B)); bad = sum(A[s] != B[s] for s in com)
    print(a, b, 'common', len(com), 'mismatch', bad)
