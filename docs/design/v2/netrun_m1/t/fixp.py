L=open('patch_t.py',encoding='utf-8').read().split('\n')
i=[k for k,l in enumerate(L) if l.startswith('rep("st[\'refn\']')][0]
j=[k for k,l in enumerate(L) if l.startswith("open(P")][0]
L[i:j]=["rep(\"st['refn'], st['ndraw'], st.get('twp', 0))\", \"st['refn'], st['ndraw'], st.get('twp', 0), st.get('fsoak', 0))\")"]
open('patch_t.py','w',encoding='utf-8').write('\n'.join(L))
