# 망자 하몬 지팡이 줍기 (동쪽): 지팡이 없는 줍기 5프레임 + 지팡이 든 대기 동작 연결
# 바닥 지팡이를 그려 넣고, 손이 닿은 뒤로는 손에 쥔 지팡이로 그림. 눈은 빨강.
import sys
from PIL import Image, ImageDraw
pick,idle,outdir=sys.argv[1:4]
R=(236,40,32,255); L=(255,150,120,255)
OUT=(27,14,14,255); W1=(144,95,75,255); W2=(108,66,52,255)
# 지팡이는 PixelLab 대기 동작의 실제 지팡이 픽셀을 그대로 떼어 씀 (손에 가린 48~53행은 위아래로 이어 채움)
_I=Image.open(sys.argv[2]); _p=_I.convert('RGBA').load()
COLS=range(48,52); ROWS=list(range(41,71))
PROF=[]
for y in ROWS:
    yy=47 if 48<=y<=53 else y
    row=[]
    for x in COLS:
        c=_p[x,yy]
        ok=c[3] and (c[:3] in [(144,95,75),(108,66,52),(86,58,51),(55,34,31)] or (c[:3]==(27,14,14) and any(_p[x+dx,yy][:3] in [(144,95,75),(108,66,52),(86,58,51),(55,34,31)] and _p[x+dx,yy][3] for dx in(-1,1)) ) or (y==41 and c[:3]==(27,14,14)))
        row.append(c if ok else None)
    PROF.append(row)
def staff(img,top,bottom):
    """top=지팡이 윗끝, bottom=아랫끝. 실제 지팡이 단면을 선을 따라 찍음"""
    px=img.load(); (x0,y0),(x1,y1)=top,bottom; n=len(PROF)
    horiz=abs(x1-x0)>abs(y1-y0)
    for i,row in enumerate(PROF):
        t=i/(n-1); cx=round(x0+(x1-x0)*t); cy=round(y0+(y1-y0)*t)
        cs=[c for c in row if c is not None]   # 단면을 가운데 정렬해 곧게
        for k,c in enumerate(cs):
            o=k-len(cs)//2
            x,y=(cx,cy+o) if horiz else (cx+o,cy)
            if 0<=x<96 and 0<=y<96: px[x,y]=c
def ground_staff(img,x0,y):
    """바닥에 누운 지팡이 (사용자 그림 기준): 왼쪽 끝은 가늘고 끝을 어둡게 막음,
    오른쪽 절반(손잡이 쪽)은 위로 1px 두꺼움. y=맨 아래 외곽선 줄"""
    px=img.load(); N=30; TH=13
    D=(86,58,51,255); M=(108,66,52,255)
    for i in range(N):
        x=x0+i
        px[x,y]=OUT                                   # 아래 외곽선
        px[x,y-1]=W1 if i%9 not in (0,) else D        # 밝은 나뭇결 (마디는 어둡게)
        if i<TH:
            px[x,y-2]=OUT                             # 가는 부분 위 외곽선
        else:
            px[x,y-2]=D if i<N-3 else M               # 두꺼운 부분 어두운 결, 끝은 조금 밝게
            px[x,y-3]=OUT                             # 두꺼운 부분 위 외곽선
    px[x0-1,y-1]=OUT                                  # 왼쪽 끝 막음
    px[x0+N,y-1]=OUT; px[x0+N,y-2]=OUT                # 오른쪽 끝 막음
def redeyes_pick(f):
    p=f.load()
    for y in range(15,50):
        for x in range(96):
            c=p[x,y]
            if c[3] and c[:3]==(192,152,117): p[x,y]=L
            elif c[3] and c[:3]==(144,95,75): p[x,y]=R
    return f
def redeyes_idle(f):
    px=f.load(); g=lambda a,b:'%02x%02x%02x'%px[a,b][:3] if px[a,b][3] else '-'
    for y in range(1,60):
        for x in range(1,80):
            if g(x-1,y)=='2e2a2b' and g(x+2,y)=='2e2a2b' and g(x,y-1)=='4a4648' and g(x+1,y-1)=='4a4648':
                px[x,y]=L; px[x+1,y]=R; px[x,y+1]=R
    return f
P=Image.open(pick); PF=[]
for i in range(P.n_frames): P.seek(i); PF.append(redeyes_pick(P.convert('RGBA')))
I=Image.open(idle); IF=[]
for i in range(I.n_frames):
    I.seek(i); b=Image.new('RGBA',(96,96),(0,0,0,0)); b.alpha_composite(redeyes_idle(I.convert('RGBA')),(6,6)); IF.append(b)
GROUND=((90,76),(61,76))          # 바닥에 누운 지팡이 (윗끝이 오른쪽)
frames=[]
for i in range(3):                # 서 있음 → 숙임 → 손이 땅에 닿음: 지팡이는 바닥에
    b=Image.new('RGBA',(96,96),(0,0,0,0)); ground_staff(b,61,77); b.alpha_composite(PF[i]); frames.append(b)
b=Image.new('RGBA',(96,96),(0,0,0,0)); staff(b,(72,47),(61,77)); b.alpha_composite(PF[3]); frames.append(b)   # 손이 지팡이 위로   # 일어나며 손에 쥠
for f in IF: frames.append(f)     # 지팡이 든 대기
for i,f in enumerate(frames): f.save(f'{outdir}/harmon_pickup_east_{i}.png')
seq=[(0,250),(1,120),(2,300),(3,150),(4,250),(5,200),(6,200),(7,200)]
fr=[];du=[]
for i,ms in seq:
    b=Image.new('RGBA',(96,96),(60,72,52,255)); b.alpha_composite(frames[i]); fr.append(b.resize((384,384),Image.NEAREST).convert('RGB')); du.append(ms)
fr[0].save(f'{outdir}/harmon_pickup_east.gif',save_all=True,append_images=fr[1:],duration=du,loop=0)
