import sys, time
path, word, cap = sys.argv[1], sys.argv[2], int(sys.argv[3])
t0 = time.time()
while time.time() - t0 < cap:
    try:
        if word in open(path).read(): print('found', round(time.time() - t0)); break
    except OSError: pass
    time.sleep(10)
else: print('timeout')
