"""역마차 바퀴 회전 + 마부 숨쉬기 (coach_east_ref.png 기준, 동쪽). 서쪽은 좌우 반전."""
import math
from PIL import Image
OUT=(0x1b,0x0e,0x0e,255); WOOD=(0x6c,0x42,0x34,255); HI=(0x90,0x5f,0x4b,255); SHADE=(0x2e,0x2a,0x2b,255)
# (cx,cy, 테 안쪽 반지름, 허브 반지름)
WHEELS=[(25.5,92.5,18.6,4.6,1.0,1.75),(100.5,97.5,14.2,4.2,0.8,1.45)]  # +살 나무폭, 외곽선폭
def spoke_dist(x,y,cx,cy,phi):
    a=math.atan2(y-cy,x-cx); r=math.hypot(x-cx,y-cy)
    k=round((a-phi)/(math.pi/6)); da=a-phi-k*math.pi/6
    return abs(r*math.sin(da))
def wheel_frames(img,n=4):
    a=img.load(); W,H=img.size; frames=[]
    for f in range(n):
        phi=f*(math.pi/6)/n
        o=img.copy(); p=o.load()
        for cx,cy,ri,rh,ww,ow in WHEELS:
            for y in range(int(cy-ri)-1,int(cy+ri)+2):
                for x in range(int(cx-ri)-1,int(cx+ri)+2):
                    r=math.hypot(x+0.5-cx,y+0.5-cy)
                    if r>=ri or r<=rh or not(0<=x<W and 0<=y<H): continue
                    # 바큇살 뒤: 원래 그림 주변 7x7에 빈칸(배경)이 많으면 투명, 아니면 차체 그늘(어두운색)
                    win=[a[xx,yy][3] for yy in range(y-3,y+4) for xx in range(x-3,x+4) if 0<=xx<W and 0<=yy<H and math.hypot(xx+0.5-cx,yy+0.5-cy)<ri]
                    bg=(0,0,0,0) if win.count(0)>=max(2,len(win)//6) else SHADE
                    d=spoke_dist(x+0.5,y+0.5,cx,cy,phi)
                    if d<ww: p[x,y]=HI if (y+0.5)<cy else WOOD
                    elif d<ow: p[x,y]=OUT
                    else: p[x,y]=bg
        frames.append(o)
    return frames
def driver_breath(img):
    """마부 상체(모자~가슴)를 1px 올린 프레임"""
    o=img.copy(); a=img.load(); p=o.load()
    for y in range(1,44):
        for x in range(113,147):
            p[x,y-1]=a[x,y]
    return o
