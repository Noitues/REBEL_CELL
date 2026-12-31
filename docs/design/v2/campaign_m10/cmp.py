import json, sys
def load(fn, tag=None):
    d = {}
    for l in open(fn):
        x = json.loads(l)
        if tag and x['tag'] != tag: continue
        d[(x['policy'], x['node'], x['seed'])] = x['lost']
    return d
a = load(sys.argv[1]); b = load(sys.argv[2], sys.argv[3])
same = [k for k in a if k in b and a[k] == b[k]]; diff = [(k, a[k], b[k]) for k in a if k in b and a[k] != b[k]]
print('paired', len([k for k in a if k in b]), 'same', len(same), 'diff', diff[:10])
