# HUD 상태판 v5 (2026-12-06): HP·공복 앞 아이콘, 경험치 옆 SP 상자 칸. 레벨 칸 안쪽은 다른 창 바탕색(남색), 숫자는 밝게
import sys, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0,'.')
from shrink_sprite import shrink
SRC,OUT,PREV=sys.argv[1:4]
O=(0x1b,0x0e,0x0e,255); NAVY=(20,24,44,255)
src=Image.open(SRC).convert('RGBA'); P=src.crop(src.getbbox()); W,H=P.size
half=P.resize((W//2,H//2),Image.NEAREST); hp=half.load(); w,h=half.size
D=(0x1b,0x0e,0x0e)
box=[(x,y) for y in range(int(h*0.55),h) for x in range(int(w*0.31),w//2) if hp[x,y][:3] in [(0x9a,0x6a,0x2e),(0xe0,0xc0,0x70),(0xc0,0x98,0x75)]]
bx0,bx1=min(x for x,_ in box),max(x for x,_ in box); by0,by1=min(y for _,y in box),max(y for _,y in box)
NAV={(0x2e,0x2a,0x2b):(20,24,44,228),(0x4a,0x46,0x48):(32,38,62,235),(0x6e,0x6a,0x6a):(46,54,84,240)}
for y in range(h):
    for x in range(w):
        if hp[x,y][3] and hp[x,y][:3] in NAV: hp[x,y]=NAV[hp[x,y][:3]]
# 레벨 칸 안쪽(금색 면 9a6a2e) → 다른 창 바탕과 같은 남색 (사용자 지정). 테두리는 그대로
for y in range(by0,by1+1):
    for x in range(bx0,bx1+1):
        if hp[x,y][:3]==(0x9a,0x6a,0x2e): hp[x,y]=NAVY
lv_center=((bx0+bx1+1)/2,(by0+by1+1)/2)
def flood(sx,sy):
    seen={(sx,sy)}; st=[(sx,sy)]
    while st:
        x,y=st.pop()
        for a,b in((1,0),(-1,0),(0,1),(0,-1)):
            u,v=x+a,y+b
            if 0<=u<w and 0<=v<h and (u,v) not in seen and hp[u,v][3] and hp[u,v][:3]==D: seen.add((u,v)); st.append((u,v))
    return seen
best=set()
for y in range(h):
    for x in range(w//4):
        if hp[x,y][:3]==D and (x,y) not in best:
            r=flood(x,y)
            if len(r)>len(best): best=r
xs=[x for x,_ in best]; ys=[y for _,y in best]; ox0,ox1,oy0,oy1=min(xs),max(xs),min(ys),max(ys)
teo=Image.open('/home/claude/fantasy/assets/portraits/teo_dialog_70x83.png').convert('RGBA')
tpal=np.array(sorted({c[:3] for c in teo.get_flattened_data() if c[3]>200}),dtype=np.int32)
iw=ox1-ox0+1
face=shrink(teo.crop((2,0,68,72)),iw/66.0*1.02,tpal,tpal[tpal.sum(1).argmin()])
lay=Image.new('RGBA',(w,h),(0,0,0,0)); lay.alpha_composite(face,(ox0+(iw-face.width)//2,oy0+1)); lp=lay.load()
for y in range(h):
    for x in range(w):
        if (x,y) not in best: lp[x,y]=(0,0,0,0)
half.alpha_composite(lay)
rows={}
for y in range(h):
    run=[x for x in range(w//3,w-2) if hp[x,y][3] and hp[x,y][:3]==D]
    if len(run)>40: rows[y]=(min(run),max(run))
ys=sorted(rows); groups=[];g=[ys[0]]
for y in ys[1:]:
    if y==g[-1]+1: g.append(y)
    else: groups.append(g); g=[y]
groups.append(g); groups=[g for g in groups if len(g)>=3]
def icon(rows_,pal):
    im=Image.new('RGBA',(len(rows_[0]),len(rows_)),(0,0,0,0)); q=im.load()
    for y,r in enumerate(rows_):
        for x,ch in enumerate(r):
            if ch in pal: q[x,y]=pal[ch]
    return im
HEART=icon([".##..##.","#rr##rr#","#rlrrrr#","#rrrrrd#",".#rrrd#.","..#rd#..","...##..."],{'#':O,'r':(200,40,36,255),'l':(255,150,120,255),'d':(140,20,20,255)})
BREAD=icon(["..####..",".#cccc#.","#cwcwcc#","#ccccbb#","#bbbbbb#",".######."],{'#':O,'c':(0xc0,0x98,0x75,255),'w':(0xe0,0xc0,0x70,255),'b':(0x90,0x5f,0x4b,255)})
GIFT=icon(["..#..#..",".#g##g#.","########","#rrgrrr#","#rrgrrd#","#rrgrdd#","########"],{'#':O,'r':(200,40,36,255),'d':(140,20,20,255),'g':(0xe0,0xc0,0x70,255)})
for g,ic in zip(groups[:2],[HEART,BREAD]):
    x0,_=rows[g[len(g)//2]]; cy=(g[0]+g[-1]+1)/2
    slot=(ox1+3+x0-2)/2
    half.alpha_composite(ic,(int(round(slot-ic.width/2)),int(round(cy-ic.height/2))))
sq=[(x,y) for y in range(int(h*0.55),h) for x in range(int(w*0.8),w) if hp[x,y][:3]==(32,38,62)]
sx=(min(x for x,_ in sq)+max(x for x,_ in sq)+1)/2; sy=(min(y for _,y in sq)+max(y for _,y in sq)+1)/2
half.alpha_composite(GIFT,(int(round(sx-GIFT.width/2)),int(round(sy-GIFT.height/2))))
half.save(OUT)
S=3; big=half.resize((w*S,h*S),Image.NEAREST); d=ImageDraw.Draw(big)
fs=glob.glob('/usr/share/fonts/**/*CJK*Bold*.tt*',recursive=True) or glob.glob('/usr/share/fonts/**/*CJK*.tt*',recursive=True)
for g,col,fr in zip(groups[:3],[(200,40,36),(222,150,48),(236,214,120)],[0.72,0.55,0.4]):
    mid=g[len(g)//2]; x0,x1=rows[mid]
    if col==(236,214,120): x0=min(x for x in range(bx1+2,w) if hp[x,mid][:3]==D)
    ww=max(1,int((x1-x0)*fr))
    d.rectangle([x0*S,g[0]*S,(x0+ww)*S-1,(g[-1]+1)*S-1],fill=col); d.rectangle([x0*S,g[0]*S,(x0+ww)*S-1,g[0]*S+1],fill=tuple(min(255,c+70) for c in col))
g=groups[0]; x0,_=rows[g[len(g)//2]]
d.text(((x0+3)*S,(g[0]+g[-1]+1)/2*S),'72 / 100',fill=(255,240,230),font=ImageFont.truetype(fs[0],20),anchor='lm')
d.text((lv_center[0]*S,lv_center[1]*S),'3',fill=(255,236,170),font=ImageFont.truetype(fs[0],26),anchor='mm')   # 밝은 금빛 숫자
bg=Image.open('/home/claude/fantasy/assets/ui/dialog/preview_1920.png').convert('RGBA')
bg.alpha_composite(big,(24,24)); bg.convert('RGB').save(PREV)
print(half.size,big.size)
