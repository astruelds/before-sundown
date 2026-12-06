"""픽셀 그림 축소 (2026-12-05, 발리 키를 테오의 절반으로): 부드럽게 줄인 뒤(LANCZOS) 원본 색으로 다시 칠하고,
바깥 윤곽 1px을 원본의 가장 진한 색으로 다시 그린다 (비교 4번 방법).
사용: python3 shrink_sprite.py 원본폴더 출력폴더 배율"""
import sys, os, glob
import numpy as np
from PIL import Image
def palette_of(files):
    cols=set()
    for f in files:
        a=np.asarray(Image.open(f).convert('RGBA')).reshape(-1,4)
        for c in np.unique(a[a[:,3]>200][:,:3],axis=0): cols.add(tuple(int(v) for v in c))
    return np.array(sorted(cols),dtype=np.int32)
def shrink(im,s,pal,dark):
    w,h=im.size; n=(max(1,round(w*s)),max(1,round(h*s)))
    r=np.asarray(im.convert('RGBA').resize(n,Image.LANCZOS)).astype(np.int32)
    op=r[...,3]>=128
    d=((r[...,None,:3]-pal[None,None])**2).sum(-1); idx=d.argmin(-1)
    out=np.zeros_like(r); out[...,:3]=pal[idx]; out[...,3]=np.where(op,255,0); out[~op]=0
    pad=np.pad(op,1); edge=op&~(pad[:-2,1:-1]&pad[2:,1:-1]&pad[1:-1,:-2]&pad[1:-1,2:])
    out[edge,:3]=dark
    return Image.fromarray(out.astype(np.uint8),'RGBA')
if __name__=='__main__':
    src,dst,s=sys.argv[1],sys.argv[2],float(sys.argv[3])
    files=sorted(glob.glob(os.path.join(src,'**','*.png'),recursive=True))
    pal=palette_of(files); dark=pal[pal.sum(1).argmin()]
    for f in files:
        o=os.path.join(dst,os.path.relpath(f,src)); os.makedirs(os.path.dirname(o),exist_ok=True)
        shrink(Image.open(f),s,pal,dark).save(o)
    print(len(files),'files, palette',len(pal))
