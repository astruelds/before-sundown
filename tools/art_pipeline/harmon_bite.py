# 잡기 4번째 프레임(GF5)에서 몸은 멈추고 머리만 앞아래로 움직여 무는 동작
import sys
from PIL import Image
d=sys.argv[1]
base=Image.open(f'{d}/harmon_grab_east_5.png').convert('RGBA'); bp=base.load()
GREY={(200,198,194),(154,150,147),(110,106,106),(74,70,72),(46,42,43),(236,40,32),(255,150,120)}
def is_head(x,y):
    if not(32<=x<=59 and y<=50): return False
    p=bp[x,y]
    if p[3]==0: return False
    if p[:3] in GREY: return True
    if p[:3]==(27,14,14):  # 외곽선: 머리 픽셀 옆이면 머리
        return any(0<=x+dx<84 and bp[x+dx,y+dy][:3] in GREY and bp[x+dx,y+dy][3] for dx,dy in((1,0),(-1,0),(0,1),(0,-1)))
    return False
H=[(x,y) for y in range(84) for x in range(84) if is_head(x,y)]
def shift(dx,dy):
    f=base.copy(); p=f.load()
    for x,y in H:
        p[x,y]=(0,0,0,0) if y<40 else bp[max(0,x-3),y] if not is_head(max(0,x-3),y) else (58,36,32,255)
    for x,y in H:
        p[x+dx,y+dy]=bp[x,y]
    return f
F=[base,shift(1,1),shift(2,2),shift(1,1)]
for i,f in enumerate(F): f.save(f'{d}/harmon_bite_east_{i}.png')
print(len(H))

# 입 앞 충격 표시 (머리가 가장 앞으로 나온 프레임에 크게, 돌아오는 프레임에 작게)
import math, random
from PIL import ImageDraw
def burst(cx,cy,r,seed,n=6):
    L=Image.new('RGBA',(84,84),(0,0,0,0)); dr=ImageDraw.Draw(L); rnd=random.Random(seed)
    def poly(R,ri):
        pts=[]
        for i in range(n*2):
            a=-math.pi/2+i*math.pi/n+rnd.uniform(-.15,.15)
            rr=R*(1 if i%2==0 else ri)*(rnd.uniform(.8,1.0) if i%2==0 else 1)
            pts.append((cx+rr*math.cos(a),cy+rr*math.sin(a)))
        return pts
    dr.polygon(poly(r+1,0.5),fill=(27,14,14,255))
    dr.polygon(poly(r,0.5),fill=(242,196,46,255))
    dr.polygon(poly(r*0.6,0.55),fill=(255,248,220,255))
    return L
M=(61,43)   # 입(수염 앞) 위치, 머리를 (2,2) 내민 상태 기준
b2=Image.open(f'{d}/harmon_bite_east_2.png').convert('RGBA'); b2.alpha_composite(burst(*M,5.5,3)); b2.save(f'{d}/harmon_bite_east_2.png')
b3=Image.open(f'{d}/harmon_bite_east_3.png').convert('RGBA'); b3.alpha_composite(burst(M[0]-1,M[1]-1,3.2,5)); b3.save(f'{d}/harmon_bite_east_3.png')
