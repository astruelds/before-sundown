"""방패 세트 재료 바꾸기 (2026-12-07): 모양은 그대로, 색·무늬만 바꿔 방패 6종을 만든다.
방패 자리 = 쇠 회색 픽셀(테·가운데 쇠)들의 볼록 껍질. 그 안의 나무 갈색과 쇠 회색만 재료 색으로 바꾼다.
사용: python3 shield_variants.py 입력폴더 출력폴더   (입력폴더 안의 png 전부, 하위 폴더 포함)"""
import sys, os, glob
import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial import ConvexHull
H=lambda s: tuple(int(s[i:i+2],16) for i in (1,3,5))
GREY=[H(c) for c in ('#2e2a2b','#4a4648','#6e6a6a','#9a9693','#c8c6c2','#eeeeea')]
WOOD=[H(c) for c in ('#37221f','#563a33','#6c4234','#905f4b')]   # 어두움 → 밝음
# 재료: 나무 4단계 대체색, 쇠 6단계 대체색, 무늬
M={
 'shield_wood':        dict(wood=WOOD, metal=GREY, pattern=None),
 'shield_wood_leather':dict(wood=[H('#563a33'),H('#9a6a2e'),H('#9a6a2e'),H('#c09875')], metal=GREY, pattern='stitch'),
 'shield_wood_iron':   dict(wood=WOOD, metal=GREY, pattern='bands'),
 'shield_iron_plate':  dict(wood=[H('#2e2a2b'),H('#4a4648'),H('#6e6a6a'),H('#9a9693')], metal=[H('#1b0e0e'),H('#2e2a2b'),H('#4a4648'),H('#6e6a6a'),H('#9a9693'),H('#c8c6c2')], pattern='rivets'),
 'shield_silver':      dict(wood=[H('#6e6a6a'),H('#9a9693'),H('#c8c6c2'),H('#eeeeea')], metal=[H('#4a4648'),H('#6e6a6a'),H('#9a6a2e'),H('#e0c070'),H('#e0c070'),H('#eeeeea')], pattern='cross_gold'),
 'shield_mithril':     dict(wood=[H('#4a4648'),H('#8fb8d8'),H('#8fb8d8'),H('#cfe6f5')], metal=[H('#4a4648'),H('#6e6a6a'),H('#9a9693'),H('#c8c6c2'),H('#eeeeea'),H('#eeeeea')], pattern='cross_white')}
def mask_of(a):
    g=np.zeros(a.shape[:2],bool)
    for c in GREY: g|=(a[...,3]>200)&(np.all(a[...,:3]==c,axis=-1))
    from scipy.ndimage import label, binary_dilation
    lab,n=label(binary_dilation(g,iterations=1),structure=np.ones((3,3)))
    if n==0: return None,None
    big=np.argmax(np.bincount(lab[g].ravel())[1:])+1 if g.any() else 0
    g=g&(lab==big)            # 눈 빛·버클 같은 떨어진 회색은 빼고 방패 덩어리만
    ys,xs=np.nonzero(g)
    if len(xs)<6: return None,None
    pts=np.c_[xs,ys]; h=ConvexHull(pts)
    m=Image.new('L',(a.shape[1],a.shape[0])); ImageDraw.Draw(m).polygon([tuple(map(int,pts[i])) for i in h.vertices],fill=255,outline=255)
    return np.array(m)>0, (xs.mean(),ys.mean(),xs.min(),xs.max(),ys.min(),ys.max())
def binary_dilation_(g):
    from scipy.ndimage import binary_dilation
    return binary_dilation(g,iterations=1)
def near_grey(a,r=2):
    g=np.zeros(a.shape[:2],bool)
    for c in GREY: g|=(a[...,3]>200)&(np.all(a[...,:3]==c,axis=-1))
    from scipy.ndimage import label
    lab,n=label(binary_dilation_(g),structure=np.ones((3,3)))
    if n: g=g&(lab==np.argmax(np.bincount(lab[g].ravel())[1:])+1)
    from scipy.ndimage import binary_dilation
    return binary_dilation(g,iterations=r)
def recolor(im,mat,back=False):
    a=np.array(im.convert('RGBA')); m,box=mask_of(a)
    if m is None: return im
    # 등 쪽(북·북동·북서)은 방패가 몸 뒤라 테두리 둘레 2px만, 앞쪽은 볼록 껍질 안 (테 맨 위 줄보다 아래만: 머리카락 보호)
    ys0=box[4]
    yy=np.arange(a.shape[0])[:,None]; rows=(yy>=ys0+1)&(yy<=box[5])   # 테 맨 아래 줄보다 아래(장화)도 제외
    m=(m&near_grey(a,2)&(yy<=box[5])) if back else (m&rows)
    out=a.copy(); spec=M[mat]
    for i,c in enumerate(WOOD):
        sel=m&(a[...,3]>200)&np.all(a[...,:3]==c,axis=-1); out[sel,:3]=spec['wood'][i]
    for i,c in enumerate(GREY):
        sel=m&near_grey(a,0 if False else 1)&(a[...,3]>200)&np.all(a[...,:3]==c,axis=-1); out[sel,:3]=spec['metal'][i]
    face=m&(a[...,3]>200)&np.any([np.all(a[...,:3]==c,axis=-1) for c in WOOD],axis=0)   # 방패 얼굴(나무였던 자리)
    cx,cy,x0,x1,y0,y1=box; P=spec['pattern']
    ys,xs=np.nonzero(face)
    for x,y in zip(xs,ys):
        if P=='bands' and (abs(y-(y0+(y1-y0)*0.33))<0.8 or abs(y-(y0+(y1-y0)*0.67))<0.8): out[y,x,:3]=H('#6e6a6a')
        if P=='stitch' and (x+y)%4==0 and abs(abs(y-cy)-(y1-y0)*0.3)<0.8: out[y,x,:3]=H('#e0c070')
        if P=='rivets' and ((x-int(cx))%5==0 and (y-int(cy))%5==0): out[y,x,:3]=H('#c8c6c2')
        if P in('cross_gold','cross_white') and (abs(x-cx)<1.0 or abs(y-cy)<1.0):
            out[y,x,:3]=H('#e0c070') if P=='cross_gold' else H('#eeeeea')
    return Image.fromarray(out)
if __name__=='__main__':
    src,dst=sys.argv[1],sys.argv[2]
    for f in sorted(glob.glob(os.path.join(src,'**','*.png'),recursive=True)):
        if f.endswith('_orig.png'): continue
        rel=os.path.relpath(f,src)
        for mat in M:
            o=os.path.join(dst,mat,rel); os.makedirs(os.path.dirname(o),exist_ok=True)
            recolor(Image.open(f),mat,back=any(k in os.path.basename(f) or k in rel for k in ('north',))).save(o)
    print('ok')
