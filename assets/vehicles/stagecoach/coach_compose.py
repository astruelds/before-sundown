"""역마차 합성 (동쪽): 마차 + 말 + 마부 + 고삐.
그리는 순서: 마차(채 2개 포함) -> 말 -> 앞쪽 채(아래 채)를 다시 위에 -> 마부 -> 고삐.
뒤쪽 채(위 채)는 말에 가려진다. 2026-12-04"""
import numpy as np
from PIL import Image
CANVAS=(260,200)
UPPER=(123,128); LOWER=(131,136)        # 채 두 줄 (마차 200 캔버스 y)
SHAFT_X0=140; EXT=30                   # 채 시작 x, 늘리는 길이
HORSE_OFF=(111,33)                     # 말 160 캔버스 -> 합성 위치 (발이 바퀴와 같은 땅)
DRIVER_OFF=(95,4)                       # 마부 125% (sit_x125, 80x115)
HAND=(61,74)                           # 마부 80x115 안 손끝
BIT0=(123,63)                          # 말 160 안 재갈 고리 (프레임마다 추적)
REIN=(0x2e,0x1d,0x27,255); REIN_HI=(0x56,0x3a,0x33,255)

def shaft_rows(coach):
    """x>=150에 픽셀이 있는 줄을 묶어 (위 채, 아래 채) 줄 범위를 찾는다 (굴러갈 때 차체가 흔들려 프레임마다 다름)"""
    a=coach.load(); W,H=coach.size
    ys=[y for y in range(H) if any(a[x,y][3] for x in range(150,W))]
    g=[];
    for y in ys:
        if g and y==g[-1][-1]+1: g[-1].append(y)
        else: g.append([y])
    g=[r for r in g if len(r)>=3]
    return [(r[0],r[-1]) for r in g[:2]]

def extend_shafts(coach):
    """채 끝부분을 EXT만큼 오른쪽으로 밀고, 빈 곳은 채 몸통 기둥을 반복해 채운다"""
    W,H=coach.size; out=Image.new('RGBA',(W+EXT,H),(0,0,0,0)); out.alpha_composite(coach)
    a=coach.load(); o=out.load()
    for y0,y1 in shaft_rows(coach):
        tip=[x for x in range(SHAFT_X0,W) if any(a[x,y][3] for y in range(y0,y1+1))]
        xe=max(tip); cut=xe-8
        for y in range(y0-1,y1+2):
            for x in range(cut,W): o[x,y]=(0,0,0,0)
            for x in range(cut,xe+1): o[x+EXT,y]=a[x,y]
            for x in range(cut,cut+EXT): o[x,y]=a[cut-1,y]
    return out

def lower_shaft_layer(coach_ext):
    L=Image.new('RGBA',coach_ext.size,(0,0,0,0)); a=coach_ext.load(); l=L.load()
    y0,y1=shaft_rows(coach_ext.crop((0,0,coach_ext.size[0]-EXT,coach_ext.size[1])))[1]
    for y in range(y0-1,y1+2):
        for x in range(SHAFT_X0,coach_ext.size[0]):
            if a[x,y][3]: l[x,y]=a[x,y]
    return L

_tpl=None
def find_bit(horse):
    global _tpl
    arr=np.asarray(horse.convert('RGBA')).astype(int)
    if _tpl is None:
        _tpl=arr[BIT0[1]-3:BIT0[1]+4,BIT0[0]-3:BIT0[0]+4].copy(); return BIT0
    best=None
    for dy in range(-8,9):
        for dx in range(-8,9):
            x,y=BIT0[0]+dx,BIT0[1]+dy
            p=arr[y-3:y+4,x-3:x+4]; e=np.abs(p-_tpl).sum()
            if best is None or e<best[0]: best=(e,x,y)
    return best[1],best[2]

def draw_rein(img,p0,p1,sag=4):
    o=img.load(); n=int(max(abs(p1[0]-p0[0]),abs(p1[1]-p0[1]))*1.5)+1
    pts=[]
    for i in range(n+1):
        t=i/n; x=p0[0]+(p1[0]-p0[0])*t; y=p0[1]+(p1[1]-p0[1])*t+sag*4*t*(1-t)
        pts.append((round(x),round(y)))
    for (x,y) in pts:
        if 0<=x<img.width and 0<=y<img.height: o[x,y]=REIN
    for (x,y) in pts[len(pts)//5:len(pts)*4//5]:       # 가운데 위쪽에 1px 밝은 선 (가죽 광택)
        if 0<=x<img.width and 0<=y-1<img.height and o[x,y-1]!=REIN: pass

def compose(coach,horse,driver,bg=None,dy=0,hdy=0):
    ce=extend_shafts(coach); low=lower_shaft_layer(ce)
    S=Image.new('RGBA',CANVAS,bg or (0,0,0,0))
    S.alpha_composite(ce,(0,dy))
    S.alpha_composite(horse,(HORSE_OFF[0],HORSE_OFF[1]+hdy))
    S.alpha_composite(low,(0,dy))
    S.alpha_composite(driver,(DRIVER_OFF[0],DRIVER_OFF[1]+dy))
    bx,by=find_bit(horse)
    draw_rein(S,(DRIVER_OFF[0]+HAND[0],DRIVER_OFF[1]+HAND[1]+dy),(HORSE_OFF[0]+bx,HORSE_OFF[1]+by+hdy))
    return S
