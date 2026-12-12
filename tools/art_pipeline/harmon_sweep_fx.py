"""망자 하몬 휘두르기 → 옆구리에서 세운 초승달())이 생겨 앞으로 약 2m 날아감 (2026-12-06, 사용자 스케치).
받은 east 9프레임: 0~4 지팡이를 뒤로 당김 → 5 대기(기 모으기: 옆구리에 보라 빛이 모임) → 6·7 휘두름(초승달 생김) → 초승달이 날아가는 동안 8 자세 유지.
초승달 = 앞쪽으로 볼록한 세운 초승달, 가운데가 두껍고 위아래 끝이 뾰족."""
import sys, math, random
from PIL import Image, ImageDraw, ImageChops
src=sys.argv[1] if len(sys.argv)>1 else '/mnt/user-data/uploads/e38f90a7-image.gif'
out=sys.argv[2] if len(sys.argv)>2 else 'harmon_sweep_fx.gif'
CW=180; H=84
SPAWN=(54,50)   # 옆구리(허리 앞) — 초승달이 생기는 곳
FLY=64          # 2m = 64px
RY=20; RX=15    # 초승달 반높이, 볼록한 정도
im=Image.open(src); fr=[]
for i in range(im.n_frames): im.seek(i); fr.append(im.convert('RGBA').copy())
OUT=(27,14,14); PURP=(160,112,208); LAV=(203,176,236); CREAM=(238,238,234); DPURP=(58,35,80)
def ell(cx,cy,rx,ry):
    m=Image.new('L',(CW,H),0); ImageDraw.Draw(m).ellipse([cx-rx,cy-ry,cx+rx,cy+ry],fill=255); return m
def paint(L,m,col,a):
    L.paste(Image.new('RGBA',(CW,H),col+(255,)),(0,0),m.point(lambda v: a if v>127 else 0))
TILT=-18  # 사용자 스케치 각도: 위 끝이 앞으로 기울어짐 (시계 방향 약 18도)
def crescent(x,k=1.0,alpha=255,streak=True):
    """x: 초승달 앞쪽 끝 위치. 세운 ')' 모양 = 큰 타원에서 왼쪽으로 옮긴 타원을 뺌"""
    cy=SPAWN[1]; ry=RY*k; rx=RX*k; cx=x-rx
    band=ImageChops.subtract(ell(cx,cy,rx,ry),ell(cx-rx*0.62,cy,rx*1.0,ry*1.04))
    core=ImageChops.subtract(ell(cx-0.6,cy,rx-1.2,ry*0.92),ell(cx-rx*0.62,cy,rx*1.0,ry*1.02))
    lite=ImageChops.subtract(ell(cx-0.6,cy,rx-1.2,ry*0.92),ell(cx-rx*0.35,cy,rx*0.98,ry*0.95))
    edge=ImageChops.subtract(ell(cx-0.6,cy,rx-1.2,ry*0.9),ell(cx-1.8,cy,rx-1.2,ry*0.9))
    L=Image.new('RGBA',(CW,H),(0,0,0,0))
    paint(L,band,OUT,alpha); paint(L,core,PURP,alpha); paint(L,lite,LAV,alpha); paint(L,edge,CREAM,alpha)
    if streak:  # 뒤로 남는 속도선
        d=ImageDraw.Draw(L); back=x-rx*2-2
        for dy,ln in [(-ry*0.55,10),(0,14),(ry*0.55,10)]:
            d.line([back-ln,cy+dy,back,cy+dy],fill=LAV+(int(alpha*0.7),))
    return L.rotate(TILT,resample=Image.NEAREST,center=(cx,cy))
def gather(t):
    """대기(기 모으기): 옆구리에 보라 빛 알갱이가 모인다. t=0..1"""
    L=Image.new('RGBA',(CW,H),(0,0,0,0)); d=ImageDraw.Draw(L); rnd=random.Random(int(t*10)); x,y=SPAWN
    for k in range(6):
        a=rnd.uniform(0,2*math.pi); r=(1-t)*14+2
        px,py=x+r*math.cos(a),y+r*math.sin(a)*1.3
        d.rectangle([px,py,px+1,py+1],fill=LAV+(255,))
    rr=2+3*t; d.ellipse([x-rr,y-rr*1.6,x+rr,y+rr*1.6],fill=PURP+(int(120+100*t),))
    return L
BG=(60,72,50,255)
seq=[(0,110,None),(1,90,None),(2,90,None),(3,90,None),(4,90,None),
     (5,120,('g',0.2)),(5,120,('g',0.5)),(5,120,('g',0.8)),(5,140,('g',1.0)),   # 기 모으기 0.5초
     (5,120,('g',0.9)),(5,120,('g',1.0)),(5,120,('g',0.9)),   # 다 모인 채 0.36초 더 멈춤 (사용자 요청)
     (6,45,('c',SPAWN[0]+4,0.6,255)),(7,50,('c',SPAWN[0]+12,1.0,255))]
for s in range(1,7):  # 날아감 6프레임, 끝에서 흐려짐
    x=SPAWN[0]+12+FLY*s/6; a=255 if s<5 else (170 if s==5 else 90)
    seq.append((8 if s>1 else 7,55,('c',x,1.0,a)))
seq.append((8,300,None))
frames=[];dur=[]
for i,ms,c in seq:
    S=Image.new('RGBA',(CW,H),BG); S.alpha_composite(fr[i])
    if c and c[0]=='g': S.alpha_composite(gather(c[1]))
    if c and c[0]=='c': S.alpha_composite(crescent(c[1],c[2],c[3]))
    frames.append(S.resize((CW*4,H*4),Image.NEAREST)); dur.append(ms)
frames[0].save(out,save_all=True,append_images=frames[1:],duration=dur,loop=0,disposal=2)
# 게임용: 초승달 한 장(날아가는 동안 위치만 옮김) + 생기는 장면 + 기 모으기 4장
def crop(L): bb=L.getbbox(); return L.crop(bb)
crop(crescent(120,1.0,255,False)).save(out.replace('.gif','_crescent.png'))
crop(crescent(120,1.0,255,True)).save(out.replace('.gif','_crescent_streak.png'))
crop(crescent(120,0.6,255,False)).save(out.replace('.gif','_crescent_spawn.png'))
for n,t in enumerate([0.2,0.5,0.8,1.0]): crop(gather(t)).save(out.replace('.gif',f'_gather_{n}.png'))
