"""수평 방패 공격 조합 (2026-12-08).
- 원본: 쓸어치기(오른쪽→왼쪽) 5방향 + 대기 3방향 + 회전 그림 8방향 (캔버스 84/88).
- atk1_sweep  : 쓸어치기 그대로 (빠진 방향 = 반대쪽 좌우 반전)
- atk2_back   : 쓸어치기를 거꾸로 재생 = 왼쪽→오른쪽 되돌려 쓸기
- atk3_spin   : 회전 그림 8장을 시계 방향으로 이어 한 바퀴 (제자리 방향에서 시작·끝)
- sk_whirl    : 같은 한 바퀴를 두 번 (뱅글뱅글 베기)
- 타격 프레임은 한 장 더 넣는다 (hit_frames.json). 모두 88×88, 발 위치 (44,72)에 맞춤."""
import glob,json,os,shutil,sys,numpy as np
from PIL import Image, ImageOps
sys.path.insert(0,'/home/claude/tools_fix')
from ref_fill import mmask
SRC=sys.argv[1]; OUT=sys.argv[2]
D=['south','south-east','east','north-east','north','north-west','west','south-west']
MIR={'south-east':'south-west','south-west':'south-east','east':'west','west':'east','north-east':'north-west','north-west':'north-east','south':'south','north':'north'}
ANG={'east':0,'south-east':45,'south':90,'south-west':135,'west':180,'north-west':-135,'north':-90,'north-east':-45}
CW=['south','south-west','west','north-west','north','north-east','east','south-east']   # 화면에서 시계 방향
def foot(im):
    a=np.array(im)[...,3]>0; ys,xs=np.nonzero(a); yb=ys.max(); return int(round(xs[ys>=yb-3].mean())),yb
def norm(im,ref=None):
    im=im.convert('RGBA'); c=Image.new('RGBA',(88,88)); fx,fy=ref or foot(im); c.alpha_composite(im,(44-fx,72-fy)); return c
def anim(name,d):
    base=glob.glob(f'{SRC}/animations/{name}*')[0]
    if glob.glob(f'{base}/{d}/*.png'): fs,fl=sorted(glob.glob(f'{base}/{d}/*.png')),0
    elif glob.glob(f'{base}/{MIR[d]}/*.png'): fs,fl=sorted(glob.glob(f'{base}/{MIR[d]}/*.png')),1
    else: return None,None
    ims=[Image.open(f).convert('RGBA') for f in fs]
    if fl: ims=[ImageOps.mirror(i) for i in ims]
    ref=foot(ims[0]); return [norm(i,ref) for i in ims],('반전 ← '+MIR[d] if fl else '원본')
def rot(d):
    p=f'{SRC}/rotations/{d}.png'; return norm(Image.open(p))
def hit_index(fr,d,lo=2,hi=6):
    u=np.array([np.cos(np.radians(ANG[d])),np.sin(np.radians(ANG[d]))]); best=(-1e9,lo)
    for i in range(lo,min(hi,len(fr)-1)+1):
        a=np.array(fr[i]); m=mmask(a)
        if m.sum()<5: continue
        sy,sx=np.argwhere(m).mean(0); v=(sx-44)*u[0]+(sy-50)*u[1]
        if v>best[0]: best=(v,i)
    return best[1]
def save(nm,d,fr,h):
    fr=fr[:h+1]+[fr[h].copy()]+fr[h+1:]
    os.makedirs(f'{OUT}/{nm}/{d}',exist_ok=True)
    for i,im in enumerate(fr): im.save(f'{OUT}/{nm}/{d}/{i:02d}.png')
shutil.rmtree(OUT,ignore_errors=True); rep={}; HF={}
for nm in ['idle_flat','atk1_sweep','atk2_back','atk3_spin','sk_whirl']: rep[nm]={}; HF[nm]={}
for d in D:
    fr,how=anim('idle_breathing',d)
    if fr is None: fr,how=[rot(d)]*4,'회전 그림 정지 (대기 원본 없음)'
    os.makedirs(f'{OUT}/idle_flat/{d}',exist_ok=True)
    for i,im in enumerate(fr): im.save(f'{OUT}/idle_flat/{d}/{i:02d}.png')
    rep['idle_flat'][d]=how
    sw,how=anim('swinging',d)
    h=hit_index(sw,d); save('atk1_sweep',d,sw,h); rep['atk1_sweep'][d]=how; HF['atk1_sweep'][d]=h
    bk=sw[::-1]; h2=hit_index(bk,d); save('atk2_back',d,bk,h2); rep['atk2_back'][d]='쓸어치기 거꾸로 ('+how+')'; HF['atk2_back'][d]=h2
    k=CW.index(d); order=[CW[(k+j)%8] for j in range(9)]
    sp=[rot(x) for x in order]; save('atk3_spin',d,sp,4); HF['atk3_spin'][d]=4
    rep['atk3_spin'][d]='회전 그림 시계 방향 한 바퀴: '+'→'.join(order)
    wh=[rot(CW[(k+j)%8]) for j in range(17)]; save('sk_whirl',d,wh,4); HF['sk_whirl'][d]=4
    rep['sk_whirl'][d]='한 바퀴 두 번 (타격 = 반 바퀴마다, 게임에서는 도는 동안 띠 360° 판정)'
json.dump(rep,open(f'{OUT}/report.json','w'),ensure_ascii=False,indent=1)
json.dump({'note_ko':'타격 프레임(방향마다), h와 h+1이 같은 그림','hit':HF},open(f'{OUT}/hit_frames.json','w'),ensure_ascii=False,indent=1)
print(json.dumps(HF['atk1_sweep']),json.dumps(HF['atk2_back']))
