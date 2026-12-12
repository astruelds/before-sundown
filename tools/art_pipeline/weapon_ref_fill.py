"""사용자가 고쳐 준 '잘림' 모음 그림을 길잡이로, 64 틀 밖 빠진 무기 픽셀만 채운다."""
import glob,os,sys,json,numpy as np
from PIL import Image
from scipy.ndimage import label, binary_dilation
H=lambda s: np.array([int(s[i:i+2],16) for i in (1,3,5)])
METAL=[H(c) for c in ('#2e2a2b','#4a4648','#6e6a6a','#9a9693','#c8c6c2','#eeeeea')]
BG=np.array([58,72,52])
KO={'Idle':'대기','Walking':'걷기','Running':'달리기','Taking_Punch':'맞기','Falling_Back_Death':'쓰러짐','Front_Flip':'구르기','Throw_Object':'던지기','dashing':'달려베기','holding':'막기','jumping':'도약내려찍기','raising_both_arms_high_above_the_head_an':'상단들기','raising_both_arms_high_above_the_head_th':'1타','spinning':'3타','swinging':'2타'}
DK=['south','south-east','east','north-east','north','north-west','west','south-west']
def mmask(a):
    m=np.zeros(a.shape[:2],bool)
    for c in METAL: m|=(a[...,3]>0)&np.all(a[...,:3]==c,-1)
    return m
def clipped(a):
    W=a.shape[0];o=(W-64)//2;m=mmask(a)
    return max(m[o].sum(),m[o+63].sum(),m[:,o].sum(),m[:,o+63].sum())>=3
def cells(ch):
    out=[]
    for d in DK:
        p=f'{ch}/rotations/{d}.png'
        if clipped(np.array(Image.open(p).convert('RGBA'))): out.append(('rot',d,p,[p]))
    for a in sorted(os.listdir(f'{ch}/animations')):
        for d in DK:
            fs=sorted(glob.glob(f'{ch}/animations/{a}/{d}/*.png'))
            bad=[f for f in fs if clipped(np.array(Image.open(f).convert('RGBA')))]
            if bad: out.append((a,d,bad[0],bad))
    return out
def ref_cell(ref,k,W,s):
    """사용자 그림에서 k번째 칸의 캐릭터 캔버스(W×W 네이티브)를 뽑아 낸다."""
    C=104;cols=8
    x=(k%cols)*C; y=(k//cols)*(C+18)
    ox=x+(C-W)//2; oy=y+18+(C-W)//2      # 네이티브 좌표 (내 그림은 ×2, 사용자 그림은 ×2s)
    sc=2*s; R=np.zeros((W,W,3))
    for j in range(W):
        for i in range(W):
            cx=(ox+i+0.5)*sc; cy=(oy+j+0.5)*sc
            xi,yi=int(cx),int(cy)
            if 0<=yi<ref.shape[0] and 0<=xi<ref.shape[1]: R[j,i]=ref[yi,xi]
            else: R[j,i]=BG
    return R
def align(a,R,o):
    """안쪽 상자 불투명 픽셀이 가장 잘 맞는 ±3 이동"""
    al=a[...,3]>0; best=(1e18,0,0)
    for dy in range(-3,4):
        for dx in range(-3,4):
            Rs=np.roll(np.roll(R,dy,0),dx,1)
            e=np.abs(Rs[al][:, :3]-a[al][:,:3]).sum()
            if e<best[0]: best=(e,dy,dx)
    return best[1],best[2]
def patch_from_ref(a,R):
    W=a.shape[0];o=(W-64)//2
    dy,dx=align(a,R,o); R=np.roll(np.roll(R,dy,0),dx,1)
    fg=np.linalg.norm(R-BG,axis=-1)>38
    inside=np.zeros((W,W),bool); inside[o:o+64,o:o+64]=True
    cand=fg&~inside&(a[...,3]==0)
    # 잘린 무기에 붙은 덩어리만
    m=mmask(a); lab,n=label(cand|m,structure=np.ones((3,3)))
    keep=np.isin(lab,[i for i in np.unique(lab[m]) if i]); cand&=keep
    # 색 맞추기: 쇠 6색 + 테두리 + 자루색 중 가장 가까운 색
    pal=np.array(METAL+[H('#1b0e0e'),H('#563a33'),H('#6c4234'),H('#905f4b')])
    new=a.copy(); ys,xs=np.nonzero(cand)
    for y,x in zip(ys,xs):
        c=pal[np.argmin(np.linalg.norm(pal-R[y,x],axis=1))]; new[y,x,:3]=c; new[y,x,3]=255
    return new,cand,(dy,dx)

def shift(m,dy,dx):
    out=np.zeros_like(m); H_,W_=m.shape[:2]
    ys=slice(max(dy,0),H_+min(dy,0)); yd=slice(max(-dy,0),H_+min(-dy,0))
    xs=slice(max(dx,0),W_+min(dx,0)); xd=slice(max(-dx,0),W_+min(-dx,0))
    out[ys,xs]=m[yd,xd]; return out
def propagate(ref_a,ref_new,a,R=8,thr=0.55):
    """참고 프레임(ref_a→ref_new)에서 더한 픽셀을, 쇠 모양이 가장 잘 맞게 옮겨 a에 붙인다."""
    W=a.shape[0];o=(W-64)//2
    add=(ref_new[...,3]>0)&(ref_a[...,3]==0)
    if add.sum()==0: return a,0,0
    mr=mmask(ref_a); mf=mmask(a)
    best=(0,0,0)
    for dy in range(-R,R+1):
        for dx in range(-R,R+1):
            s=shift(mr,dy,dx); inter=(s&mf).sum(); uni=(s|mf).sum()
            if uni and inter/uni>best[0]: best=(inter/uni,dy,dx)
    iou,dy,dx=best
    if iou<thr: return a,0,iou
    addS=shift(add,dy,dx); colS=shift(ref_new,dy,dx)
    inside=np.zeros((W,W),bool); inside[o:o+64,o:o+64]=True
    cand=addS&~inside&(a[...,3]==0)
    lab,n=label(cand|mf,structure=np.ones((3,3)))
    cand&=np.isin(lab,[i for i in np.unique(lab[mf]) if i])
    new=a.copy(); new[cand]=colS[cand]
    return new,int(cand.sum()),iou
def fix_raw(ch,refpng,outdir):
    """원본 폴더 ch를 복사한 outdir 안에서 잘린 프레임을 고친다. 결과 기록 반환."""
    import shutil
    shutil.rmtree(outdir,ignore_errors=True); shutil.copytree(ch,outdir)
    ref=np.array(Image.open(refpng).convert('RGB')).astype(float); s=ref.shape[1]/1664
    log=[]
    for k,(anim,d,first,bad) in enumerate(cells(ch)):
        a=np.array(Image.open(first).convert('RGBA')); W0=a.shape[0]
        if W0==64: b=np.zeros((96,96,4),np.uint8); b[16:80,16:80]=a; a=b
        Rr=ref_cell(ref,k,a.shape[0],s); new,c,sh=patch_from_ref(a,Rr)
        def save(arr,path):
            if W0==64 and arr.shape[0]==96: arr=arr[16:80,16:80]  # 회전 그림은 64 유지(밖은 못 그림)
            Image.fromarray(arr).save(path.replace(ch,outdir))
        if anim=='rot':
            # 64 회전 그림은 틀 밖을 담을 수 없음 → 96 캔버스로 따로 저장
            Image.fromarray(new).save(f'{outdir}/rotations/{d}_96.png'); log.append((anim,d,1,1,[]));continue
        save(new,first); ok=1; fails=[]
        for f in bad[1:]:
            b=np.array(Image.open(f).convert('RGBA'))
            nb,n,iou=propagate(a,new,b)
            if n: save(nb,f); ok+=1
            else: fails.append((os.path.basename(f),round(float(iou),2)))
        log.append((anim,d,ok,len(bad),fails))
    return log
