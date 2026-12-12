# HUD 상태판 v4 (2026-12-06): 팔각형 얼굴 + HP·공복·레벨·경험치. PixelLab 2배 판 → 남색 → 절반 → 얼굴 넣기
import sys, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0,'.')
from shrink_sprite import shrink
SRC,OUT,PREV=sys.argv[1:4]
src=Image.open(SRC).convert('RGBA'); P=src.crop(src.getbbox()); p=P.load(); W,H=P.size
NAV={(0x2e,0x2a,0x2b):(20,24,44,228),(0x4a,0x46,0x48):(32,38,62,235),(0x6e,0x6a,0x6a):(46,54,84,240)}
for y in range(H):
    for x in range(W):
        if p[x,y][3] and p[x,y][:3] in NAV: p[x,y]=NAV[p[x,y][:3]]
half=P.resize((W//2,H//2),Image.NEAREST); hp=half.load(); w,h=half.size
D=(0x1b,0x0e,0x0e)
def flood(sx,sy):
    seen={(sx,sy)}; st=[(sx,sy)]
    while st:
        x,y=st.pop()
        for a,b in((1,0),(-1,0),(0,1),(0,-1)):
            u,v=x+a,y+b
            if 0<=u<w and 0<=v<h and (u,v) not in seen and hp[u,v][3] and hp[u,v][:3]==D: seen.add((u,v)); st.append((u,v))
    return seen
# 팔각형 안: 왼쪽 1/3에서 가장 큰 어두운 덩어리
best=set()
for y in range(h):
    for x in range(w//3):
        if hp[x,y][:3]==D and (x,y) not in best:
            r=flood(x,y)
            if len(r)>len(best): best=r
xs=[x for x,_ in best]; ys=[y for _,y in best]; ox0,ox1,oy0,oy1=min(xs),max(xs),min(ys),max(ys)
print('octagon inside',ox0,oy0,ox1,oy1)
teo=Image.open('/home/claude/fantasy/assets/portraits/teo_dialog_70x83.png').convert('RGBA')
tpal=np.array(sorted({c[:3] for c in teo.get_flattened_data() if c[3]>200}),dtype=np.int32)
iw,ih=ox1-ox0+1,oy1-oy0+1
face=shrink(teo.crop((2,0,68,72)),iw/66.0*1.02,tpal,tpal[tpal.sum(1).argmin()])
fx=ox0+(iw-face.width)//2; fy=oy0+1
lay=Image.new('RGBA',(w,h),(0,0,0,0)); lay.alpha_composite(face,(fx,fy))
lp=lay.load()
for y in range(h):
    for x in range(w):
        if (x,y) not in best: lp[x,y]=(0,0,0,0)
half.alpha_composite(lay); half.save(OUT)
# 미리보기 (3배, 왼쪽 위, 대화창 화면)
S=3; big=half.resize((w*S,h*S),Image.NEAREST); d=ImageDraw.Draw(big); bp=half.load()
rows={}
for y in range(h):
    run=[x for x in range(w//3,w-2) if bp[x,y][3] and bp[x,y][:3]==D]
    if len(run)>40: rows[y]=(min(run),max(run))
ys=sorted(rows); groups=[];g=[ys[0]]
for y in ys[1:]:
    if y==g[-1]+1: g.append(y)
    else: groups.append(g); g=[y]
groups.append(g); groups=[g for g in groups if len(g)>=3]; print([(g[0],g[-1],rows[g[0]]) for g in groups])
fs=glob.glob('/usr/share/fonts/**/*CJK*Bold*.tt*',recursive=True) or glob.glob('/usr/share/fonts/**/*CJK*.tt*',recursive=True)
gold0=[x for y in range(h) for x in range(w//3,w//2) if bp[x,y][:3]==(0x9a,0x6a,0x2e)]
gold_right=max(gold0)
COL=[(200,40,36),(222,150,48),(236,214,120)]; FR=[0.72,0.55,0.4]
for g,col,fr in zip(groups[:3],COL,FR):
    mid=g[len(g)//2]; x0,x1=rows[mid]; y0,y1=g[0],g[-1]
    if col==(236,214,120):
        x0=min(x for x in range(gold_right+3,w) if bp[x,mid][:3]==D)+1   # 경험치 막대는 레벨 칸 오른쪽부터
    ww=max(1,int((x1-x0)*fr))
    d.rectangle([x0*S,y0*S,(x0+ww)*S-1,(y1+1)*S-1],fill=col); d.rectangle([x0*S,y0*S,(x0+ww)*S-1,y0*S+1],fill=tuple(min(255,c+70) for c in col))
g=groups[0]; x0,_=rows[g[len(g)//2]]
d.text(((x0+3)*S,(g[0]+g[-1])/2*S-12),'72 / 100',fill=(255,240,230),font=ImageFont.truetype(fs[0],20))
# 레벨 칸: 금색 네모 (9a6a2e 영역) 중심
gold=[(x,y) for y in range(int(h*0.55),h) for x in range(w//3,w//2) if bp[x,y][:3]==(0x9a,0x6a,0x2e)]   # 아래쪽 레벨 칸의 금색만 (HP 막대 테두리 제외)
gx=(min(x for x,_ in gold)+max(x for x,_ in gold)+1)/2; gy=(min(y for _,y in gold)+max(y for _,y in gold)+1)/2   # 금색 네모의 정중앙
f=ImageFont.truetype(fs[0],26); d.text((gx*S,gy*S),'3',fill=(40,20,10),font=f,anchor='mm')   # 글자 가운데를 네모 가운데에 (Godot: Label 가로·세로 가운데 정렬)
bg=Image.open('/home/claude/fantasy/assets/ui/dialog/preview_1920.png').convert('RGBA')
bg.alpha_composite(big,(24,24)); bg.convert('RGB').save(PREV)
print(half.size, big.size)
