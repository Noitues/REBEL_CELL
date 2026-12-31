p = 'D:/rc_tmp/combat_concepts/D4_N1/fights.py'
s = open(p, encoding='utf-8').read()
a = """    tag, policy, node, n0, n1 = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5])
"""
b = """    tag, policy, node, n0, n1 = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5])
    try: skip = open(HERE + '/skip_tags.txt').read().split()     # queued probes dropped after a result made them moot
    except OSError: skip = []
    if tag in skip: print(f'{tag} {policy} {node}: skipped (skip_tags.txt)', flush=True); sys.exit(0)
"""
assert s.count(a) == 1; s = s.replace(a, b); open(p, 'w', encoding='utf-8').write(s); print('ok')
