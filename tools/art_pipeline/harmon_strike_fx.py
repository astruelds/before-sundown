"""망자 하몬 지팡이 내려치기: 받은 프레임 재배열 + 땅 충격파 (2026-12-06).
순서: 뒤로 들어 올림(0~6) → 6번에서 멈춤(예고) → 거꾸로 빠르게(4,3,2,1) → 0번 땅 닿음 + 앞쪽 위로 뻗는 들쭉날쭉한 충격 별 4단계 (사용자 스케치 기준) → 멈춤(빈틈).
충격파 중심 = 지팡이 끝 (64,70) (east 프레임 기준, 84x84)."""
import sys
from PIL import Image, ImageDraw
src=sys.argv[1] if len(sys.argv)>1 else '/mnt/user-data/uploads/4d4b65fe-image.gif'
out=sys.argv[2] if len(sys.argv)>2 else 'harmon_staff_strike_fx.gif'
TIP=(64,70)
im=Image.open(src); fr=[]
for i in range(im.n_frames): im.seek(i); fr.append(im.convert('RGBA').copy())
CREAM=(238,238,234,255); GOLD=(224,192,112,255); DUST=(192,152,117,255); GREY=(154,150,147,255); PURP=(160,112,208,255); DPURP=(58,35,80,255)
CW=124  # 앞으로 퍼지는 충격파가 잘리지 않게 넓힌 캔버스 (캐릭터는 왼쪽 0에 둠)
def arc(d,cx,cy,rx,ry,col,w=1):
    for k in range(w): d.arc([cx-rx-k,cy-ry-k,cx+rx+k,cy+ry+k],-80,80,fill=col)
import math, random
LAV=(203,176,236,255); OUT=(27,14,14,255)
def burst(d,cx,cy,r,seed,a0=-110,a1=15,n=5,inner=0.62):
    """앞쪽 위로 뻗는 들쭉날쭉한 충격 별 (만화 효과선 모양). a0~a1도 범위에만 가시."""
    rnd=random.Random(seed); pts=[(cx,cy)]
    for i in range(n*2+1):
        t=math.radians(a0+(a1-a0)*i/(n*2))
        rr=r*(rnd.uniform(0.75,1.15) if i%2==0 else rnd.uniform(inner*0.8,inner*1.1))
        if i==n*2: rr*=2/3  # 땅에 붙은 마지막 불꽃은 1/3 줄임 (2026-12-06)
        pts.append((cx+rr*math.cos(t),cy+rr*math.sin(t)))
    return pts
def fx(stage):
    L=Image.new('RGBA',(CW,84),(0,0,0,0)); d=ImageDraw.Draw(L); x,y=TIP
    if stage==0:
        R,seed=12,1
    elif stage==1:
        R,seed=26,2
    elif stage==2:
        R,seed=34,3
    else:
        R,seed=34,4
    p=burst(d,x+2,y,R,seed)
    def scale(k): return [(x+2+(px-x-2)*k,y+(py-y)*k) for px,py in p]
    if stage<3:
        d.polygon(p,fill=OUT); d.polygon(scale(0.86),fill=PURP); d.polygon(scale(0.6),fill=LAV); d.polygon(scale(0.32),fill=CREAM)
    else:  # 사라지는 단계: 테두리만 흐리게 + 조각
        d.polygon(scale(0.9),outline=(160,112,208,140))
        for dx,dy in [(20,-22),(28,-12),(12,-28),(32,-4)]: d.rectangle([x+dx,y+dy,x+dx+1,y+dy+1],fill=(203,176,236,160))
    # 땅 균열 (계속 남음)
    if stage>=1:
        d.line([x,y,x+9,y-1],fill=DPURP); d.line([x+9,y-1,x+16,y+1],fill=DPURP)
    return L
BG=(60,72,50,255); seq=[(0,120,None),(1,90,None),(2,90,None),(3,90,None),(4,90,None),(5,90,None),(6,450,None),(4,45,None),(3,45,None),(2,45,None),(1,45,None),(0,60,0),(0,70,1),(0,80,2),(0,90,3),(0,350,None)]
frames=[];dur=[]
for i,ms,st in seq:
    S=Image.new('RGBA',(CW,84),BG); S.alpha_composite(fr[i])
    if st is not None: S.alpha_composite(fx(st))
    frames.append(S.resize((CW*4,336),Image.NEAREST)); dur.append(ms)
frames[0].save(out,save_all=True,append_images=frames[1:],duration=dur,loop=0,disposal=2)
# 효과만 따로 (게임에서 겹쳐 쓰기)
for s in range(4): fx(s).crop((TIP[0]-12,TIP[1]-16,CW,TIP[1]+12)).save(out.replace('.gif',f'_impact_{s}.png'))
