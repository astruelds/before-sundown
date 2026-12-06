"""잉크 남쪽(정면) 눈을 사용자 참고 그림 모양으로 다시 찍기 (2026-12-05).
두 눈을 같은 높이·같은 모양으로 좌우 대칭: 위 1줄 진한 눈꺼풀, 아래 2줄 = [금색, 진한 동공, 금색]. 두 눈 사이 3px, 참고 그림 확대 모양(주황→연노랑, 녹색 동공, 안쪽 칸 1px 아래).
원래 남은 금빛·호박 조각은 얼굴 색으로 지운다. ink_eyes.py 다음에 실행."""
import glob, os
import numpy as np
from PIL import Image
from scipy import ndimage
S=0.45
os.chdir('/home/claude/fantasy/assets/characters_pixellab/ink')
EYE=[(224,192,112),(154,106,46),(192,152,117)]
O=(204,150,76,255); Y=(240,214,138,255); PG=(62,82,58,255); PD=(40,56,40,255); P=(27,14,14,255); LID=(27,14,14,255); FACE=(46,42,43,255)
WARM=[(224,192,112),(154,106,46),(192,152,117),(255,232,150)]
n=0
for f in sorted(glob.glob('large/pixellab/**/south/*.png',recursive=True))+['large/pixellab/Idle/rotations/south.png']:
    a=np.asarray(Image.open(f).convert('RGBA')).astype(int)
    m=np.zeros(a.shape[:2],bool)
    for c in EYE: m|=(a[...,3]>200)&(np.abs(a[...,:3]-c).sum(-1)<20)
    lab,k=ndimage.label(ndimage.binary_dilation(m,iterations=2)); lab=np.where(m,lab,0)
    cs=[]
    for i in range(1,k+1):
        ys,xs=np.where(lab==i)
        if len(xs)>=2: cs.append((xs.mean(),ys.mean()))
    if len(cs)!=2: continue
    o=f.replace('large/pixellab','pixellab',1); sm=Image.open(o).convert('RGBA'); px=sm.load(); W,H=sm.size
    (x1,y1),(x2,y2)=sorted(cs)
    cx=((x1+x2)/2+0.5)*S; y=int(((y1+y2)/2+0.5)*S)
    L=int(round(cx-3)); R=L+6   # 눈 가운데끼리 6px = 눈 사이 3px
    # 눈 둘레의 남은 따뜻한 색 지우기
    for yy in range(y-4,y+3):
        for xx in range(L-3,R+4):
            if 0<=xx<W and 0<=yy<H and px[xx,yy][3] and any(sum(abs(px[xx,yy][j]-c[j]) for j in range(3))<30 for c in WARM): px[xx,yy]=FACE
    # 참고 그림을 확대해 그대로 옮긴 눈 (2026-12-05): 날카로운 테두리 없이 부드럽게, 안쪽 칸이 1px 아래.
    # 칸 = 바깥/가운데/안쪽 (오른눈은 반전). 행은 y-2..y+1
    #   바깥: 눈꺼풀 y-2, 주황 y-1, 연노랑 y
    #   가운데: 눈꺼풀 y-2, 녹색 동공 y-1, 진한 녹색 동공 y
    #   안쪽: 눈꺼풀 y-1, 주황 y, 연노랑 y+1
    COLS=[[(-2,LID),(-1,O),(0,Y)],[(-2,LID),(-1,PG),(0,PD)],[(-1,LID),(0,O),(1,Y)]]
    for ex,flip in ((L,False),(R,True)):
        for dx in (-1,0,1):
            col=(dx+1) if not flip else (1-dx)
            for dy,c in COLS[col]:
                X,Y_=ex+dx,y+dy
                if 0<=X<W and 0<=Y_<H and px[X,Y_][3]: px[X,Y_]=c
    sm.save(o); n+=1
print('south frames',n)
