import sys,glob,numpy as np
sys.path.insert(0,'/home/claude/tools_fix')
from ref_fill import mmask
from PIL import Image
from scipy.ndimage import label, binary_dilation, binary_closing
OUT=np.array([0x1b,0x0e,0x0e]); K4=np.array([[0,1,0],[1,1,1],[0,1,0]],bool)
def clean(a):
    al=a[...,3]>0; m=mmask(a); o=al&np.all(a[...,:3]==OUT,-1)
    other=al&~m&~o
    near_other=binary_dilation(other,iterations=1)
    # 쇠 둘레의 테두리 중 몸·머리카락에 닿지 않은 것 → 지우고 다시 그림
    rm=o&binary_dilation(m,iterations=2)&~near_other
    a=a.copy(); a[rm]=0
    # 쇠 구멍 메우기 (작은 틈)
    mc=binary_closing(mmask(a),structure=np.ones((2,2)))&(a[...,3]==0)&binary_dilation(mmask(a),iterations=1)
    if mc.any():
        ys,xs=np.nonzero(mc)
        for y,x in zip(ys,xs):
            nb=a[max(y-1,0):y+2,max(x-1,0):x+2].reshape(-1,4); nb=nb[mmask(nb.reshape(1,-1,4))[0]] if False else nb
            cols=[tuple(c[:3]) for c in nb if c[3]>0 and mmask(c.reshape(1,1,4))[0,0]]
            if len(cols)>=4: a[y,x,:3]=max(set(cols),key=cols.count); a[y,x,3]=255
    ring=binary_dilation(mmask(a),structure=K4)&(a[...,3]==0)
    a[ring]=[0x1b,0x0e,0x0e,255]
    lab,k=label(a[...,3]>0,structure=np.ones((3,3))); sz=np.bincount(lab.ravel()); big=sz[1:].argmax()+1
    for j in range(1,k+1):
        if j!=big and sz[j]<15: a[lab==j]=0
    return a
if __name__=='__main__':
    for f in sys.argv[1:]:
        Image.fromarray(clean(np.array(Image.open(f).convert('RGBA')))).save(f)
