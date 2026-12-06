"""잉크 작은 그림에 눈 다시 찍기 (2026-12-05 확정 모양, 사용자 참고 그림 기준).
원본에서 금빛 눈 덩어리를 찾아 줄인 그림 자리로 옮긴다.
- 정면 쪽 눈(원본 덩어리 폭 4px 이상): 가로 3 x 세로 2. 양옆 금색, 가운데 세로 동공(진한 색)
- 옆 쪽 눈(폭 3px 이하): 가로 1 x 세로 2. 위 금색, 아래 진한 호박
사용: python3 ink_eyes.py [배율]"""
import glob, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
S=float(sys.argv[1]) if len(sys.argv)>1 else 0.45
os.chdir('/home/claude/fantasy/assets/characters_pixellab/ink')
EYE=[(224,192,112),(154,106,46),(192,152,117)]
G=(224,192,112,255); A=(154,106,46,255); P=(27,14,14,255)
def paint(px,W,H,pts):
    for X,Y,c in pts:
        if 0<=X<W and 0<=Y<H and px[X,Y][3]: px[X,Y]=c
def eyes(large_path, sm):
    a=np.asarray(Image.open(large_path).convert('RGBA')).astype(int)
    m=np.zeros(a.shape[:2],bool)
    for c in EYE: m|=(a[...,3]>200)&(np.abs(a[...,:3]-c).sum(-1)<20)
    lab,k=ndimage.label(ndimage.binary_dilation(m,iterations=2),structure=np.ones((3,3)))
    lab=np.where(m,lab,0)  # 가까운 조각(눈 하나가 동공으로 갈라진 것)은 한 눈으로 묶는다
    px=sm.load(); W,H=sm.size; n=0
    widths=[np.ptp(np.where(lab==i)[1])+1 for i in range(1,k+1) if (lab==i).any()]
    both_front=len(widths)==2 and min(widths)>=3  # 정면에서 두 눈이 다 보이면 둘 다 정면 눈
    for i in range(1,k+1):
        ys,xs=np.where(lab==i)
        if len(xs)<2: continue
        if (np.abs(a[ys,xs,:3]-EYE[0]).sum(-1)<20).sum()==0: continue
        x=int((xs.mean()+0.5)*S); y=int((ys.mean()+0.5)*S)
        if xs.max()-xs.min()+1>=4 or (both_front and xs.max()-xs.min()+1>=3):
            paint(px,W,H,[(x-1,y-1,G),(x,y-1,P),(x+1,y-1,G),(x-1,y,G),(x,y,P),(x+1,y,G)])
        else:
            paint(px,W,H,[(x,y-1,G),(x,y,A)])
        n+=1
    return n
if __name__=='__main__':
    n=0
    for f in sorted(glob.glob('large/pixellab/**/*.png',recursive=True)):
        o=f.replace('large/pixellab','pixellab',1)
        sm=Image.open(o).convert('RGBA'); n+=eyes(f,sm); sm.save(o)
    print('eyes',n)
