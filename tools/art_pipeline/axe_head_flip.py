"""도끼 머리 뒤집기 (2026-12-08). 기본(--mode haft): 자루 선을 축으로 도끼 머리를 거울처럼 뒤집어 날이 자루 반대편(위)으로 가게 한다 — 사용자 예시 방식. --mode top: 머리 윗변 축 위아래 뒤집기(옛 방식).
 상단 자세에서 도끼 머리가 자루 끝에 아래로 처진 그림을, 자루 끝(머리 윗변)을 축으로 위아래 뒤집어 날이 위로 가게 한다.
도끼 머리 = 쇠 회색 덩어리(가장 큰 것) + 그 둘레 1px 외곽선. 사용: python3 axe_head_flip.py 입력.gif 출력폴더"""
import sys, os
import numpy as np
from PIL import Image, ImageSequence
from scipy.ndimage import label, binary_dilation
H=lambda s: tuple(int(s[i:i+2],16) for i in (1,3,5))
GREY=[H(c) for c in ('#2e2a2b','#4a4648','#6e6a6a','#9a9693','#c8c6c2','#eeeeea')]
OUTL=[H('#1b0e0e'),H('#2e2a2b')]
def flip_head(im):
    a=np.array(im.convert('RGBA')); al=a[...,3]>0
    g=np.zeros(al.shape,bool)
    for c in GREY: g|=al&np.all(a[...,:3]==c,axis=-1)
    lab,n=label(g,structure=np.ones((3,3)))
    if n==0: return im
    big=np.argmax(np.bincount(lab[g].ravel())[1:])+1; head=lab==big
    ring=binary_dilation(head,iterations=1)&al&~head
    ol=np.zeros(al.shape,bool)
    for c in OUTL: ol|=np.all(a[...,:3]==c,axis=-1)
    m=head|(ring&ol)
    ys,xs=np.nonzero(m)
    out=a.copy(); out[m]=0
    if MODE=='top':
        py=ys.min()
        for y,x in zip(ys,xs):
            ny=2*py-y
            if 0<=ny<a.shape[0]: out[ny,x]=a[y,x]
    else:
        # 자루가 도끼 머리에 닿는 줄(y)을 축으로 위아래 뒤집기: 자루가 머리 가운데를 지나게 되고 날은 자루 반대편(위)으로
        BR=[H(c) for c in ('#37221f','#563a33','#6c4234','#905f4b','#432925')]
        br=np.zeros(al.shape,bool)
        for c in BR: br|=np.all(a[...,:3]==c,axis=-1)
        touch=binary_dilation(m,iterations=1)&br&~m
        ty,tx=np.nonzero(touch)
        py=ty.mean() if len(ty) else ys.min()
        for y,x in zip(ys,xs):
            ny=int(round(2*py-y))
            if 0<=ny<a.shape[0]: out[ny,x]=a[y,x]
    # 머리가 있던 자리에 남은 외곽선 부스러기 지우기
    al2=out[...,3]>0; lab2,n2=label(al2,structure=np.ones((3,3)))
    if n2>1:
        sz=np.bincount(lab2.ravel())
        for i in range(1,n2+1):
            if sz[i]<20: out[lab2==i]=0
    return Image.fromarray(out)
MODE='haft'
if __name__=='__main__':
    if '--mode' in sys.argv: MODE=sys.argv[sys.argv.index('--mode')+1]
    src,dst=sys.argv[1],sys.argv[2]; os.makedirs(dst,exist_ok=True)
    for i,f in enumerate(ImageSequence.Iterator(Image.open(src))):
        flip_head(f).save(f'{dst}/{i:02d}.png')
