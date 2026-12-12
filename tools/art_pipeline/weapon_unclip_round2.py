import sys,glob,os,json,numpy as np
sys.path.insert(0,'/home/claude/tools_fix')
from ref_fill import mmask,shift
from PIL import Image
from scipy.ndimage import label
OUTL=np.array([0x1b,0x0e,0x0e])
def cutscore(a):
    """64 틀 경계에서 바깥이 비어 있는 쇠/테두리 픽셀 수 (곧게 잘린 정도)"""
    W=a.shape[0];o=(W-64)//2;al=a[...,3]>0;m=mmask(a)|(al&np.all(a[...,:3]==OUTL,-1))
    # 쇠에 붙은 테두리만
    s=0
    for side in ('t','b','l','r'):
        if side=='t': line=m[o]&~al[o-1]&(mmask(a)[o]|mmask(a)[o+1])
        if side=='b': line=m[o+63]&~al[o+64]&(mmask(a)[o+63]|mmask(a)[o+62])
        if side=='l': line=m[:,o]&~al[:,o-1]&(mmask(a)[:,o]|mmask(a)[:,o+1])
        if side=='r': line=m[:,o+63]&~al[:,o+64]&(mmask(a)[:,o+63]|mmask(a)[:,o+62])
        s=max(s,int(line.sum()))
    return s
def outside_part(a):
    W=a.shape[0];o=(W-64)//2;al=a[...,3]>0;ins=np.zeros((W,W),bool);ins[o:o+64,o:o+64]=True
    return al&~ins
def run(root,loops=3):
    files=sorted(glob.glob(f'{root}/animations/*/*/*.png'))
    arr={f:np.array(Image.open(f).convert('RGBA')) for f in files}
    for it in range(loops):
        good={f for f in files if cutscore(arr[f])<3 and outside_part(arr[f]).sum()>=8}
        bad=[f for f in files if cutscore(arr[f])>=3]
        fixed=0
        for f in bad:
            a=arr[f];W=a.shape[0];o=(W-64)//2;d=f.split('/')[-2]
            mf=mmask(a); best=(0,None,0,0)
            for g in good:
                if g.split('/')[-2]!=d or arr[g].shape!=a.shape: continue
                mg=mmask(arr[g])
                for dy in range(-10,11):
                    for dx in range(-10,11):
                        s=shift(mg,dy,dx); inter=(s&mf).sum()
                        if inter<10: continue
                        iou=inter/((s|mf).sum())
                        if iou>best[0]: best=(iou,g,dy,dx)
            iou,g,dy,dx=best
            if g is None or iou<0.6: continue
            b=arr[g]; outg=shift(outside_part(b),dy,dx); col=shift(b,dy,dx)
            ins=np.zeros((W,W),bool);ins[o:o+64,o:o+64]=True
            cand=outg&~ins&(a[...,3]==0)
            lab,n=label(cand|mf,structure=np.ones((3,3)))
            cand&=np.isin(lab,[i for i in np.unique(lab[mf]) if i])
            if cand.sum()<3: continue
            new=a.copy();new[cand]=col[cand]
            if cutscore(new)<cutscore(a): arr[f]=new;fixed+=1
        print('round',it,'bad',len(bad),'fixed',fixed)
        if not fixed: break
    for f in files: Image.fromarray(arr[f]).save(f)
    return [f for f in files if cutscore(arr[f])>=3]
if __name__=='__main__':
    rem=run(sys.argv[1]); print('남음',len(rem)); json.dump(rem,open(sys.argv[1]+'_remain.json','w'))
