"""사용자 그림으로 직접 채운 프레임(정답)을 같은 방향 모든 프레임에 옮겨 붙인다. 테두리로만 닫았던 곳도 덮어씀."""
import sys,glob,json,os,numpy as np
sys.path.insert(0,'/home/claude/tools_fix')
from ref_fill import mmask,shift,cells
from PIL import Image
from scipy.ndimage import label
OUTL=np.array([0x1b,0x0e,0x0e])
def run(raw,fixed,round2json):
    ex=[f.replace(raw,fixed) for (a,d,first,bad) in cells(raw) if a!='rot' for f in [first]]
    ex+=json.load(open(round2json))
    ex=[f for f in ex if os.path.exists(f)]
    E={f:np.array(Image.open(f).convert('RGBA')) for f in ex}
    files=sorted(glob.glob(f'{fixed}/animations/*/*/*.png')); changed=0
    for f in files:
        a=np.array(Image.open(f).convert('RGBA'));W=a.shape[0];o=(W-64)//2
        d=f.split('/')[-2]; mf=mmask(a)
        if mf.sum()<10: continue
        ins=np.zeros((W,W),bool);ins[o:o+64,o:o+64]=True
        best=(0,None,0,0)
        for g,b in E.items():
            if g.split('/')[-2]!=d or b.shape!=a.shape: continue
            mg=mmask(b)&ins
            for dy in range(-8,9):
                for dx in range(-8,9):
                    s=shift(mg,dy,dx); inter=(s&mf&ins).sum()
                    if inter<10: continue
                    iou=inter/((s|(mf&ins)).sum())
                    if iou>best[0]: best=(iou,g,dy,dx)
        iou,g,dy,dx=best
        if g is None or iou<0.7: continue
        b=E[g]; outsideb=shift((b[...,3]>0)&~ins,dy,dx); col=shift(b,dy,dx)
        free=(a[...,3]==0)|np.all(a[...,:3]==OUTL,-1)
        from scipy.ndimage import binary_dilation as _bd
        near=_bd(mmask(b),iterations=1)&(mmask(b)|np.all(b[...,:3]==OUTL,-1))
        cand=shift(near,dy,dx)&free
        lab,n=label(cand|mf,structure=np.ones((3,3)))
        cand&=np.isin(lab,[i for i in np.unique(lab[mf]) if i])
        cand&=~np.all(col[...,:3]==a[...,:3],-1)|(a[...,3]==0)
        if cand.sum()==0: continue
        a[cand]=col[cand]; Image.fromarray(a).save(f); changed+=1
    return changed
if __name__=='__main__':
    print(run(*sys.argv[1:4]))
