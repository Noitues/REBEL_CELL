import numpy as np
from PIL import Image, ImageDraw
G='D:/rc_tmp/ws1/kit/docs/handoff/art_fw1/port/refs/workshop/golden/'
C='D:/rc_tmp/ws1/cap/'
names=[('tesla','rest'),('shotgun','rest'),('laneg','rest'),('mine','rest'),('barricade','rest'),('pistol','rest'),('mortar','rest'),('cryo','rest')]
bg=(60,66,80,255)
def over(im):
    b=Image.new('RGBA',im.size,bg); b.alpha_composite(im.convert('RGBA')); return b
rows=[]
stats=[]
for n,s in names:
    g=Image.open(G+f'card_{n}_{s}.png').convert('RGBA'); o=Image.open(C+f'card_{n}_{s}.png').convert('RGBA')
    if g.size!=o.size: print('size',n,g.size,o.size)
    ga=np.asarray(over(g)).astype(int)[:,:,:3]; oa=np.asarray(over(o)).astype(int)[:,:,:3]
    d=np.abs(ga-oa).max(axis=2)
    stats.append((n,round(float(d.mean()),2),round(float((d>40).mean())*100,2)))
    dm=Image.fromarray(np.clip(d*3,0,255).astype('uint8')).convert('RGB')
    row=Image.new('RGB',(202*3+20,252),(30,30,30)); row.paste(over(g).convert('RGB'),(0,0)); row.paste(over(o).convert('RGB'),(212,0)); row.paste(dm,(424,0))
    rows.append(row)
W=rows[0].width
sheet=Image.new('RGB',(W*2+10,252*4+30),(20,20,20))
for i,r in enumerate(rows): sheet.paste(r,((i%2)*(W+10),(i//2)*(252+10)))
sheet.save('D:/rc_tmp/ws1/parity_cards.png')
print(stats)
# frame
bd=Image.open('D:/rc_tmp/ws1/kit/docs/handoff/art_fw1/port/refs/workshop/frame/backdrop.png').convert('RGBA').resize((1280,720),Image.LANCZOS)
import json
fj=json.load(open('D:/rc_tmp/ws1/kit/docs/handoff/art_fw1/port/refs/workshop/frame/frame.json'))
fr=[('tesla','selected'),('shotgun','rest'),('laneg','rest'),('mine','hover'),('barricade','rest'),('pistol','poor')]
ours=bd.copy()
for i,(n,s) in enumerate(fr):
    x,y=fj['slots'][i]; im=Image.open(C+f'frame_{i}_{n}_{s}.png').convert('RGBA')
    ours.alpha_composite(im,(x-12,y-12))
gold=Image.open(G+'frame_workshop.png').convert('RGB')
gap=np.abs(np.asarray(gold).astype(int)-np.asarray(ours.convert('RGB')).astype(int)).max(axis=2)
print('frame mean diff',gap.mean())
fs=Image.new('RGB',(1280,720*2+10),(20,20,20)); fs.paste(gold,(0,0)); fs.paste(ours.convert('RGB'),(0,730)); fs.save('D:/rc_tmp/ws1/parity_frame.png')
# all ids
import glob,os
ids=sorted(os.path.basename(p)[4:-4] for p in glob.glob(C+'all_*.png'))
cols=11; rr=(len(ids)+cols-1)//cols
al=Image.new('RGB',(cols*204,rr*254),bg[:3])
for k,i in enumerate(ids):
    im=Image.open(C+f'all_{i}.png').convert('RGBA'); t=Image.new('RGBA',im.size,bg); t.alpha_composite(im); al.paste(t.convert('RGB'),((k%cols)*204,(k//cols)*254))
al.save('D:/rc_tmp/ws1/all_cards.png'); print(len(ids),al.size)
# one sheet: frame (golden above, ours below) beside the eight cards (golden | ours | diff)
a=Image.open('D:/rc_tmp/ws1/parity_frame.png'); b=Image.open('D:/rc_tmp/ws1/parity_cards.png')
sh=Image.new('RGB',(a.width+b.width+10,max(a.height,b.height)),(20,20,20)); sh.paste(a,(0,0)); sh.paste(b,(a.width+10,0)); sh.save('D:/rc_tmp/ws1/parity_sheet.png')
import shutil; shutil.copy('D:/rc_tmp/ws1/cap/weapons_screen.png','D:/rc_tmp/ws1/weapons_screen.png')
