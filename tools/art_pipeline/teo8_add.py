"""usage: teo8_add.py ACTION FPS LOOP(0/1) down=ID down_right=ID right=ID up_right=ID up=ID"""
import json, os, sys; sys.path.insert(0,'/home/claude/pack_tools')
from clean import clean_frame
from PIL import Image, ImageSequence, ImageOps
act,fps=sys.argv[1],int(sys.argv[2]); mode=sys.argv[3]; loop=mode=='1'
ids=dict(a.split('=') for a in sys.argv[4:])
R='/home/claude/teo8'; OUT=R+'/sprites/c01/teo'; meta=json.load(open(R+'/metadata.json'))
tp=set(l.strip().lower().lstrip('#') for l in open('/home/claude/assets_in/c01v2/teo_original_palette.hex') if l.strip())
rows={}; report=[]
for d in ['down','down_right','right','up_right','up','down_left','left','up_left']:
    if d not in ids: continue
    fr=[x.convert('RGBA').copy() for x in ImageSequence.Iterator(Image.open(f'/mnt/user-data/uploads/{ids[d]}-image.gif'))]
    extra=sum(1 for x in fr for p in x.getdata() if p[3] and '%02x%02x%02x'%p[:3] not in tp)
    # baseline from walk-style: use first frame's bottom (standing) when not loop, else lowest
    base=(max(x.getbbox()[3] for x in fr) if loop else (fr[-1].getbbox()[3] if mode=='last' else fr[0].getbbox()[3]))-1
    W=fr[0].width; row=[]; rem_total=0
    for i,x in enumerate(fr):
        im,rem,_=clean_frame(x); rem_total+=rem
        c=Image.new('RGBA',(96,96)); c.paste(im,((96-W)//2,79-base)); n=f'{act}_{d}_{i+1:02d}.png'; c.save(f'{OUT}/{n}'); row.append(c)
        meta[n]={'size':[96,96],'foot':[48,79],'fps':fps,'loop':loop,'source':f'PixelLab 8dir Teo {act} ({d})'}
    rows[d]=row; report.append(f'{d}: {len(fr)}f canvas{W} offpalette{extra} removed{rem_total}')
for d,s in [('down_left','down_right'),('left','right'),('up_left','up_right')]:
    if s in rows and d not in rows:
        if os.path.exists(f'{OUT}/{act}_{d}_01.png'): rows[d]=[Image.open(f).convert('RGBA') for f in sorted(__import__('glob').glob(f'{OUT}/{act}_{d}_[0-9]*.png'))]
        else: rows[d]=[ImageOps.mirror(c) for c in rows[s]]
json.dump(meta,open(R+'/metadata.json','w'),ensure_ascii=False,indent=1)
pos={'up_left':(0,0),'up':(1,0),'up_right':(2,0),'left':(0,1),'right':(2,1),'down_left':(0,2),'down':(1,2),'down_right':(2,2)}
n=max(len(r) for r in rows.values()); S=3; frames=[]
for t in range(n+(0 if loop else 4)):
    c=Image.new('RGB',(3*96*S,3*96*S),(92,110,64))
    for d,(cx,cy) in pos.items():
        if d in rows:
            r=rows[d]; im=r[t%len(r) if loop else min(t,len(r)-1)].resize((96*S,96*S),Image.NEAREST); c.paste(im,(cx*96*S,cy*96*S),im)
    frames.append(c)
frames[0].save(f'/home/claude/c01_review/teo8_{act}_compass.gif',save_all=True,append_images=frames[1:],duration=int(1000/fps),loop=0)
sh=Image.new('RGBA',(n*104-8,5*104-8))
for r,d in enumerate(['down','down_right','right','up_right','up']):
    for i,c in enumerate(rows.get(d,[])): sh.paste(c,(i*104,r*104))
sh.save(f'{R}/c01_teo_{act}.png')
bg=Image.new('RGBA',sh.size,(92,110,64,255)); bg.alpha_composite(sh); bg.resize((sh.width*2,sh.height*2),Image.NEAREST).save(f'/tmp/teo8_{act}_grid.png')
print('\n'.join(report))
