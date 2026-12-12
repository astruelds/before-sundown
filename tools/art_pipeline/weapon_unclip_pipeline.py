import sys,json,glob,numpy as np
sys.path.insert(0,'/home/claude/tools_fix')
from ref_fill import fix_raw,ref_cell,patch_from_ref,mmask
import round2,round3
from PIL import Image
OUTL=np.array([0x1b,0x0e,0x0e,255],np.uint8)
def opencut(a):
    W=a.shape[0];o=(W-64)//2;al=a[...,3]>0;m=mmask(a);s=0
    for line,out in ((m[o],al[o-1]),(m[o+63],al[o+64]),(m[:,o],al[:,o-1]),(m[:,o+63],al[:,o+64])):
        s=max(s,int((line&~out).sum()))
    return s
def cap(a):
    W=a.shape[0];o=(W-64)//2;al=a[...,3]>0;m=mmask(a);n=a.copy()
    for i in range(W):
        if m[o,i] and not al[o-1,i]: n[o-1,i]=OUTL
        if m[o+63,i] and not al[o+64,i]: n[o+64,i]=OUTL
        if m[i,o] and not al[i,o-1]: n[i,o-1]=OUTL
        if m[i,o+63] and not al[i,o+64]: n[i,o+64]=OUTL
    return n
raw,ref1,out,r2json,ref2=sys.argv[1:6]
fix_raw(raw,ref1,out)
round2.run(out)
ref=np.array(Image.open(ref2).convert('RGB')).astype(float); s=ref.shape[1]/1664
for k,f in enumerate(json.load(open(r2json))):
    a=np.array(Image.open(f).convert('RGBA')); new,c,sh=patch_from_ref(a,ref_cell(ref,k,a.shape[0],s)); Image.fromarray(new).save(f)
print('round3',round3.run(raw,out,r2json))
n=0
for f in glob.glob(f'{out}/animations/*/*/*.png'):
    a=np.array(Image.open(f).convert('RGBA'))
    if opencut(a): Image.fromarray(cap(a)).save(f); n+=1
print('cap',n)
