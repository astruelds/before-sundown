"""맞는 장(마지막으로 베는 장)에 무기가 휘두르는 쪽으로 더 지나가는 잔상 3개를 그림에 넣는다 (사용자 2026-12-12: '앞으로도 마지막 부분에 무기 잔상').
무기 = 쇠 픽셀 + 가까운 어두운 테두리(손 피부 제외). 돌리는 중심 = 쇠 중 몸 가운데에서 가장 가까운 점(손잡이 쪽).
휘두르는 방향 = 앞 장 → 이 장의 무기 각도 변화. 잔상: 그 방향으로 11°·22°·34° 더, 진하기 55·38·22%, 밝은 은빛."""
import sys,os,glob,json,math,shutil,numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from weapon_ref_fill import mmask
STEPS=((34,0.22),(22,0.38),(11,0.55))
def weapon(a):
    op=a[...,3]>0; m=mmask(a)
    if m.sum()<8: return None
    lab,n=ndi.label(m); big=lab==(np.bincount(lab.ravel())[1:].argmax()+1)
    dark=(a[...,:3].astype(int).sum(-1)<230)&op
    skin=(a[...,0]>180)&(a[...,1]>130)&(a[...,2]>90)&(a[...,0].astype(int)-a[...,2]>40)
    w=((ndi.binary_dilation(big,iterations=1)&op)|(ndi.binary_dilation(big,iterations=2)&dark))&~skin
    return w,big
def axis(big,c):
    q=np.argwhere(big)[:,::-1].astype(float); dd=np.hypot(*(q-c).T)
    piv=q[dd.argmin()]; tip=q[dd.argmax()]; return piv,math.degrees(math.atan2(tip[1]-piv[1],tip[0]-piv[0]))
def apply(prev_png,hit_png,out_png,force=None):
    a=np.array(Image.open(hit_png).convert('RGBA')); b=np.array(Image.open(prev_png).convert('RGBA'))
    r=weapon(a); rb=weapon(b)
    if r is None or rb is None: return False
    w,big=r; c=np.array([a.shape[1]/2,a.shape[0]*0.55])
    piv,ang=axis(big,c); _,angp=axis(rb[1],c)
    dl=(ang-angp+180)%360-180; sg=1 if dl>=0 else -1        # 화면 각도(아래가 +)
    if force: sg=force
    L=np.zeros_like(a); L[w]=a[w]; G=Image.new('RGBA',(a.shape[1],a.shape[0]))
    for st,al in STEPS:
        g=np.array(Image.fromarray(L).rotate(-sg*st,center=tuple(piv),resample=Image.NEAREST)).astype(float)
        g[...,:3]=g[...,:3]*0.4+np.array([228,236,240])*0.6; g[...,3]*=al
        G.alpha_composite(Image.fromarray(g.clip(0,255).astype(np.uint8)))
    G.alpha_composite(Image.fromarray(a)); G.save(out_png); return True
def shield_mask(a):
    op=a[...,3]>200; m=mmask(a)
    if m.sum()<6: return None
    ring=ndi.binary_dilation(m,iterations=2)&op
    disc=(ndi.binary_fill_holes(ndi.binary_closing(ring,iterations=4))&op)|ring
    skin=(a[...,0]>180)&(a[...,1]>130)&(a[...,2]>90)&(a[...,0].astype(int)-a[...,2]>40)
    return disc&~skin
def apply_shield(prev_png,hit_png,out_png):
    """방패: 앞 장 → 이 장으로 방패가 날아온 길 뒤쪽에 잔상 3개 (날아온 쪽에 남음)"""
    a=np.array(Image.open(hit_png).convert('RGBA')); b=np.array(Image.open(prev_png).convert('RGBA'))
    w=shield_mask(a); wb=shield_mask(b)
    if w is None or wb is None or w.sum()<10: return False
    c1=np.argwhere(w).mean(0); c0=np.argwhere(wb).mean(0); dv=c1-c0
    n_=np.hypot(*dv)
    if n_<10: dv=dv/max(n_,1e-6)*10   # 최소 10px 뒤로
    L=np.zeros_like(a); L[w]=a[w]; G=Image.new('RGBA',(a.shape[1],a.shape[0]))
    for f,al in ((1.0,0.32),(0.66,0.5),(0.33,0.7)):
        g=np.array(Image.fromarray(L)).astype(float); g[...,:3]=g[...,:3]*0.4+np.array([228,236,240])*0.6; g[...,3]*=al
        G.alpha_composite(Image.fromarray(g.clip(0,255).astype(np.uint8)),(int(round(-dv[1]*f)),int(round(-dv[0]*f))))
    G.alpha_composite(Image.fromarray(a)); G.save(out_png); return True
if __name__=='__main__':
    SET,A=sys.argv[1],sys.argv[2]; skip=set(sys.argv[3].split(',')) if len(sys.argv)>3 else set()
    HJ=json.load(open(SET+'/hit_frames.json'))
    bak=f'/home/claude/gs/bak_ft_{os.path.basename(os.path.dirname(SET.rstrip("/")))}_{A}'
    if not os.path.exists(bak): shutil.copytree(f'{SET}/{A}',bak)
    for d,h in HJ['hit'][A].items():
        if d in skip: continue
        fs=sorted(glob.glob(f'{bak}/{d}/*.png')); dst=sorted(glob.glob(f'{SET}/{A}/{d}/*.png'))
        hits=HJ.get('multi',{}).get(A,{}).get(d,{}).get('hits',[h])
        for hh in hits:
            ok=(apply_shield if 'shield' in SET else apply)(fs[max(hh-1,0)],fs[hh],dst[hh])
            if ok and hh+1<len(dst) and open(fs[hh],'rb').read()==open(fs[hh+1],'rb').read(): shutil.copy(dst[hh],dst[hh+1])  # 같은 그림 두 장이면 둘 다
            print(A,d,'hit',hh,'ok' if ok else 'skip')
    HJ.setdefault('baked_fx_ko',{})[A]='맞는 장에 무기가 휘두르는 쪽으로 더 지나가는 잔상 3개(11°·22°·34°, 55·38·22%) — weapon_followthrough.py (2026-12-12)'
    json.dump(HJ,open(SET+'/hit_frames.json','w'),ensure_ascii=False,indent=1)
