"""exported_walk.py <program> <outdir> <seconds>: starts an exported game on its own display and plays its moves at random (seeded) through the playtest
bridge (REBEL_PLAYTEST_ACTIONS), keeps the log and a picture of each screen."""
import json,os,random,subprocess,sys,time
exe,out,limit=sys.argv[1],sys.argv[2],float(sys.argv[3])
os.makedirs(out,exist_ok=True); br=out+'/bridge'; os.makedirs(br,exist_ok=True)
for f in os.listdir(br): os.remove(br+'/'+f)
env=dict(os.environ,REBEL_PLAYTEST_ACTIONS=br,XDG_DATA_HOME=out+'/home',DISPLAY=':77')
x=subprocess.Popen(['Xvfb',':77','-screen','0','1280x720x24'],stderr=subprocess.DEVNULL); time.sleep(1.5)
log=open(out+'/game.log','w'); t0=time.time()
g=subprocess.Popen([exe,'--resolution','1280x720','--audio-driver','Dummy']+sys.argv[4:],stdout=log,stderr=subprocess.STDOUT,env=env,cwd=out)
seq=0; r=random.Random(7); shots=0; seen=[]; lastscreen=None
def call(op,ident='',args=None,to=40):
    global seq; seq+=1
    tmp=br+'/c.tmp'; json.dump({'seq':seq,'op':op,'id':ident,'args':args or {}},open(tmp,'w')); os.replace(tmp,br+'/command.json')
    e=time.time()+to
    while time.time()<e:
        if g.poll() is not None: return None
        try:
            d=json.load(open(br+'/result.json'))
            if d.get('seq')==seq: return d
        except Exception: pass
        time.sleep(.05)
    return {}
def fix(v): return str(int(v)) if isinstance(v,(int,float)) and not isinstance(v,bool) and v==int(v) else v
def shot(name):
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','x11grab','-video_size','1280x720','-i',':77','-frames:v','1',f'{out}/{name}.png'])
try:
    while time.time()-t0<limit and g.poll() is None:
        d=call('moves')
        if d is None: break
        l=d.get('listing') or d
        m=l.get('moves') or []; sc=str(l.get('screen'))
        if l.get('waiting') or not m: time.sleep(.5); continue
        if sc!=lastscreen:
            time.sleep(1.0); shots+=1; shot('%02d_%s'%(shots,''.join(c if c.isalnum() else '_' for c in sc)[:30])); print('%.0fs %s %d moves'%(time.time()-t0,sc,len(m)),flush=True); lastscreen=sc
        ok=[a for a in m if a.get('enabled',True) and not any(w in (str(a.get('id'))+str(a.get('name'))).lower() for w in ('quit','exit','settings','abandon','delete','menu','archive'))]
        if not ok: time.sleep(1); continue
        a=r.choice(ok); args={s['name']:fix(r.choice(s['values'])['value']) for s in a.get('args',[]) if s['values']}
        if a['id']=='new_campaign': args={'seed':'2'}
        q=call('act',a['id'],args)
        if a['id']=='new_campaign': 
            e=time.time()+150
            while time.time()<e:
                time.sleep(2); w=(call('moves') or {}).get('listing') or {}
                if w.get('screen') not in ('title','none','transition') and w.get('moves'): break
        seen.append((sc,a['id'])); print('   ',a['id'],'' if q is None else (q.get('ok'),str(q.get('reason') or '')[:60]),flush=True)
finally:
    print('exit',g.poll(),'moves',len(seen)); 
    if g.poll() is None: g.terminate()
    g.kill()
    try: g.wait(15)
    except Exception: g.kill()
    x.terminate()
