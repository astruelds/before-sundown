"""PixelLab 캐릭터 손에 그려진 칼날(푸른빛 밝은 회색 + 외곽선) 지우기. 2026-12-05 (브람)"""
import numpy as np
from PIL import Image
from scipy import ndimage
def blade_mask(a,ymin):
    r,g,b,al=[a[...,i].astype(int) for i in range(4)]
    lum=(r+g+b)/3
    m=(al>0)&(b>r+8)&(lum>95)
    m[:ymin]=False
    return m
def clean(im,ymin=26):
    a=np.array(im.convert('RGBA')); H,W=a.shape[:2]
    r,g,b,al=[a[...,i].astype(int) for i in range(4)]; lum=(r+g+b)/3
    cand=(al>0)&(b>=r+4)&(lum>50); cand[:ymin]=False
    # 바깥(투명)에 닿은 칼날 후보에서 시작해 이어진 후보만 (몸 안의 버클 등은 남음)
    outside=ndimage.binary_dilation(al==0,np.ones((3,3)))
    lab,n=ndimage.label(cand,np.ones((3,3)))
    rem=np.zeros_like(cand)
    for i in range(1,n+1):
        comp=lab==i
        low=np.where(comp)[0].mean()>44 and lum[comp].mean()>115   # 허리 아래 밝은 칼날 (어두운 앞치마는 제외)
        if comp.sum()>=3 and ((comp&outside).sum()>=2 or low): rem|=comp
    a[rem,3]=0
    # 칼날 외곽선: 지운 자리 옆의 어두운 픽셀 중 바깥(투명)에 많이 닿은 것
    for _ in range(3):
        al=a[...,3]>0; lum=a[...,:3].mean(2)
        nb=ndimage.convolve((~al).astype(int),np.ones((3,3)),mode='constant',cval=1)
        near=ndimage.binary_dilation(rem,np.ones((3,3)),iterations=2)
        kill=al&(lum<70)&(nb>=5)&near
        if not kill.any(): break
        a[kill,3]=0; rem|=kill
    # 칼날이 몸 앞을 가리던 자리(몸 안쪽에 생긴 빈칸)는 주변 색으로 메운다 — 빈 공간이 생기지 않게
    from collections import Counter
    for _ in range(8):
        al=a[...,3]>0
        hole=ndimage.binary_fill_holes(al)&~al
        # 칼날이 지나간 자리 중 몸 윤곽 안쪽(좌우 또는 위아래가 몸으로 막힌 곳)도 빈칸으로 본다
        row_in=np.zeros_like(al); col_in=np.zeros_like(al)
        for y in range(H):
            xs=np.where(al[y])[0]
            if len(xs): row_in[y,xs.min():xs.max()+1]=True
        for x in range(W):
            ys=np.where(al[:,x])[0]
            if len(ys): col_in[ys.min():ys.max()+1,x]=True
        hole|=rem&~al&row_in&col_in
        if not hole.any(): break
        new=a.copy(); done=False
        for y,x in zip(*np.where(hole)):
            nb=[tuple(a[yy,xx,:3]) for yy in range(max(0,y-1),min(H,y+2)) for xx in range(max(0,x-1),min(W,x+2)) if a[yy,xx,3]>0]
            if len(nb)>=3:
                new[y,x,:3]=Counter(nb).most_common(1)[0][0]; new[y,x,3]=255; done=True
        a=new
        if not done: break
    # 몸에서 떨어진 조각 제거 (가장 큰 덩어리만)
    al=a[...,3]>0; lab,n=ndimage.label(al,np.ones((3,3)))
    if n>1:
        sizes=ndimage.sum(al,lab,range(1,n+1)); big=np.argmax(sizes)+1
        a[(lab!=big)&al,3]=0
    return Image.fromarray(a)
