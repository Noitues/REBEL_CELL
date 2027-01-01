import json, sys
d = json.load(open(sys.argv[1]))
ks = sys.argv[2].split(',')
for n, o in d.items():
    for m, s in o.items():
        print('%-24s %-7s' % (n, m), ' '.join('%s=%s' % (k, s[k]) for k in ks))
