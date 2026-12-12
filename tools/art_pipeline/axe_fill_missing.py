"""도끼가 잘리거나 사라진 프레임 채우기 (2026-12-08).
같은 동작·같은 방향에서 도끼(쇠 회색)가 잘 보이는 앞뒤 프레임을 찾아, 도끼 머리 조각을 그 사이 위치(보간)에 **몸 뒤로** 붙인다.
(몸 뒤로 붙이므로 몸이 가리는 부분은 그대로 가려지고, 빈 곳에만 도끼가 나타난다.)
사용: python3 axe_fill_missing.py 동작폴더(방향 폴더들이 든 곳) [--skip death]"""
import sys, os, glob
import numpy as np
from PIL import Image
from scipy.ndimage import label, binary_dilation
H=lambda s: tuple(int(s[i:i+2],16) for i in (1,3,5))
GREY=[H(c) for c in ('#2e2a2b','#4a4648','#6e6a6a','#9a9693','#c8c6c2','#eeeeea')]
OUTL=[H('#1b0e0e'),H('#2e2a2b')]
def head_mask(a):
    al=a[...,3]>0; g=np.zeros(al.shape,bool)
    for c in GREY: g|=al&np.all(np.abs(a[...,:3].astype(int)-c)<=6,axis=-1)
    if not g.any(): return g
    lab,n=label(binary_dilation(g,iterations=1),structure=np.ones((3,3)))
    big=np.argmax(np.bincount(lab[g].ravel())[1:])+1; g=g&(lab==big)
    ol=np.zeros(al.shape,bool)
    for c in OUTL: ol|=np.all(a[...,:3]==c,axis=-1)
    return g|(binary_dilation(g,iterations=1)&al&ol)
def fix_dir(d,ratio=0.3):
    fs=sorted(glob.glob(f'{d}/*.png')); A=[np.array(Image.open(f).convert('RGBA')) for f in fs]
    M=[head_mask(a) for a in A]; cnt=[int(m.sum()) for m in M]
    ref=np.median([c for c in cnt if c>0]) if any(cnt) else 0
    good=[i for i,c in enumerate(cnt) if c>=ratio*ref]; fixed=[]
    if not good: return fixed
    for i,c in enumerate(cnt):
        if c>=ratio*ref: continue
        p=max([g for g in good if g<i],default=None); n=min([g for g in good if g>i],default=None)
        src=p if (n is None or (p is not None and i-p<=n-i)) else n
        ys,xs=np.nonzero(M[src]); cy,cx=ys.mean(),xs.mean()
        if p is not None and n is not None:
            yp,xp=np.nonzero(M[p]); yn,xn=np.nonzero(M[n]); t=(i-p)/(n-p)
            ty=yp.mean()*(1-t)+yn.mean()*t; tx=xp.mean()*(1-t)+xn.mean()*t
        else: ty,tx=cy,cx
        dy,dx=int(round(ty-cy)),int(round(tx-cx))
        out=A[i].copy(); h,w=out.shape[:2]
        for y,x in zip(ys,xs):
            ny,nx=y+dy,x+dx
            if 0<=ny<h and 0<=nx<w and out[ny,nx,3]==0: out[ny,nx]=A[src][y,x]   # 몸 뒤로
        Image.fromarray(out).save(fs[i]); fixed.append(i)
    return fixed
if __name__=='__main__':
    root=sys.argv[1]; skip=sys.argv[sys.argv.index('--skip')+1].split(',') if '--skip' in sys.argv else []
    rep={}
    for an in sorted(os.listdir(root)):
        if an in skip or not os.path.isdir(f'{root}/{an}'): continue
        for d in sorted(os.listdir(f'{root}/{an}')):
            if os.path.isdir(f'{root}/{an}/{d}'):
                f=fix_dir(f'{root}/{an}/{d}')
                if f: rep[f'{an}/{d}']=f
    print(rep)
