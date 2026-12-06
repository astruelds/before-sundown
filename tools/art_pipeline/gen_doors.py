import sys,os,json; sys.path.insert(0,'/home/claude/pack_tools')
from door_frames import find_door_seed, make
from PIL import Image
os.chdir('/home/claude/fantasy/assets/backgrounds/v0.8')
for f in os.listdir('../doors'): os.remove('../doors/'+f)
NAMES={'72/002':'빵집','72/003':'마을 교회','72/004':'이장 하몬의 집','72/005':'너와 지붕 작은 집','72/006':'붉은 기와 집','72/007':'일반주택 초가집','72/008':'테오의 집','67/001':'하슬 기준집','10/001':'도시 주택 A','10/002':'도시 주택 B','10/003':'도시 주택 C','10/004':'선술집'}
DOUBLE={'sprites/72/003.png','sprites/67/001.png'}
J={'002':((109,135),(96,104,124,150)),'003':((102,190),(86,150,118,214)),'004':((105,160),(86,148,124,180)),'005':((67,105),(53,80,81,124)),
   '006':((78,118),(64,94,94,136)),'007':((82,120),(74,94,100,130)),'008':((74,115),(62,96,88,132))}
jobs=[]
for sid,(s,b) in J.items():
    for sh in ['72','72_01','72_02']: jobs.append((f'sprites/{sh}/{sid}.png',s,b,f'sprites/72/{sid}.png',sh=='72'))
for sh in ['67','67_01']: jobs.append((f'sprites/{sh}/001.png',(84,108),(70,90,98,124),'sprites/67/001.png',sh=='67'))
for sid,(s,b) in {'001':((96,260),(80,232,112,282)),'002':((93,258),(75,228,111,283)),'003':((64,258),(52,236,78,276)),'004':((90,258),(73,230,107,281))}.items():
    jobs.append((f'sprites/10/{sid}.png',s,b,f'sprites/10/{sid}.png',True))
meta={}; tiles=[]; cache={}
for f,seed,box,base,day in jobs:
    if base not in cache:
        c=find_door_seed(Image.open(base).convert('RGBA'),seed,box)
        if base in DOUBLE:
            mid=(box[0]+box[2])//2; c=list(set(c)|set(find_door_seed(Image.open(base).convert('RGBA'),(2*mid-seed[0],seed[1]),box)))
        cache[base]=c
    comp=cache[base]
    im=Image.open(f).convert('RGBA'); half,full=make(im,comp,double=base in DOUBLE,grow=base=='sprites/72/003.png')
    stem=f.replace('sprites/','').replace('/','_')[:-4]
    half.save(f'../doors/{stem}_door_half.png'); full.save(f'../doors/{stem}_door_open.png')
    xs=[p[0] for p in comp]; ys=[p[1] for p in comp]
    meta[stem]={'name':NAMES.get(base.replace('sprites/','')[:-4],''),'source':f,'double_door':base in DOUBLE,'door_rect_xywh':[min(xs),min(ys),max(xs)-min(xs)+1,max(ys)-min(ys)+1]}
    if day:
        bb=(min(xs)-9,min(ys)-12,max(xs)+10,max(ys)+6)
        row=Image.new('RGBA',((bb[2]-bb[0])*3+8,bb[3]-bb[1]),(96,122,72,255))
        for i,x in enumerate([im,half,full]): row.alpha_composite(x.crop(bb),(i*(bb[2]-bb[0]+4),0))
        tiles.append(row)
json.dump(meta,open('../doors/doors.json','w'),ensure_ascii=False,indent=1)
cols=2; per=(len(tiles)+1)//2; colW=max(t.width for t in tiles)+10
H=max(sum(t.height+4 for t in tiles[i*per:(i+1)*per]) for i in range(cols))
S=Image.new('RGBA',(colW*cols,H),(60,70,50,255))
for ci in range(cols):
    y=0
    for t in tiles[ci*per:(ci+1)*per]: S.alpha_composite(t,(ci*colW,y)); y+=t.height+4
S.resize((S.width*3,S.height*3),Image.NEAREST).save('/home/claude/c01_review/doors_all.png')
out=[]
for stem,src,bb in [('72_003','sprites/72/003.png',(77,138,128,220)),('67_001','sprites/67/001.png',(60,80,108,130))]:
    ims=[Image.open(src).convert('RGBA'),Image.open(f'../doors/{stem}_door_half.png'),Image.open(f'../doors/{stem}_door_open.png')]
    w=bb[2]-bb[0]; row=Image.new('RGBA',(w*3+8,bb[3]-bb[1]),(96,122,72,255))
    for i,x in enumerate(ims): row.alpha_composite(x.crop(bb),(i*(w+4),0))
    out.append(row)
S=Image.new('RGBA',(max(r.width for r in out),sum(r.height+4 for r in out)),(60,70,50,255));y=0
for r in out: S.alpha_composite(r,(0,y)); y+=r.height+4
S.resize((S.width*4,S.height*4),Image.NEAREST).save('/home/claude/c01_review/doors_double_check.png')
print(len(meta))
