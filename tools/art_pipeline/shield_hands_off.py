"""남쪽 방패: 방패 테를 바깥에서 잡은 손을 지우고 테를 이어 그린다 (2026-12-08).
고쳐 둔 회전 그림(rotations/south.png)과 원래 그림(south_orig.png)의 차이 = 손 자리.
각 프레임에서 원래 방패 원판의 위치를 찾아(±12px) 그 차이를 그대로 덮는다. 원판이 잘 맞을 때만."""
import glob,sys,numpy as np
from PIL import Image
R='/home/claude/fantasy/assets/characters_pixellab/teo_set_shield/'
fix=np.array(Image.open(R+'rotations/south.png').convert('RGBA')).astype(int)
org=np.array(Image.open(R+'rotations/south_orig.png').convert('RGBA')).astype(int)
diff=np.any(fix!=org,-1)
ys,xs=np.nonzero(diff); y0,y1,x0,x1=ys.min()-6,ys.max()+6,xs.min()-2,xs.max()+2
# 원판(방패) 템플릿: 손 자리를 뺀, 차이 상자 안의 원래 픽셀
T=org[y0:y1+1,x0:x1+1]; Tm=(T[...,3]>0)&~diff[y0:y1+1,x0:x1+1]
# 방패 원판 타원 (고친 회전 그림에서): 테 회색 + 나무색
GREY=[(0x6e,0x6a,0x6a),(0xc8,0xc6,0xc2),(0x9a,0x96,0x93),(0x4a,0x46,0x48),(0x2e,0x2a,0x2b),(0xee,0xee,0xea)]
gm=np.zeros(fix.shape[:2],bool)
for c in GREY: gm|=(fix[...,3]>0)&np.all(fix[...,:3]==c,-1)
gy,gx=np.nonzero(gm[30:,:]); gy=gy+30
ECY,ECX=(gy.min()+gy.max())/2,(gx.min()+gx.max())/2; ERY,ERX=(gy.max()-gy.min())/2+0.5,(gx.max()-gx.min())/2+0.5
def fit(a):
    H,W=a.shape[:2]; best=(1e18,None)
    for oy in range(0,H-T.shape[0]+1):
        for ox in range(0,W-T.shape[1]+1):
            P=a[oy:oy+T.shape[0],ox:ox+T.shape[1]]
            e=np.abs(P[...,:3]-T[...,:3])[Tm].sum(-1)
            bad=(e>30).mean()
            if bad<best[0]: best=(bad,(oy,ox))
    return best
def fix_frame(path,thr=0.25):
    a=np.array(Image.open(path).convert('RGBA')).astype(int)
    bad,(oy,ox)=fit(a)
    if bad>thr: return False,round(bad,2)
    D=diff[y0:y1+1,x0:x1+1]; Fx=fix[y0:y1+1,x0:x1+1]
    reg=a[oy:oy+T.shape[0],ox:ox+T.shape[1]]
    reg[D]=Fx[D]
    # 테 바깥 옆구리에 남은 손·팔 조각 지우기
    cy,cx=ECY-y0+oy,ECX-x0+ox
    H,W=a.shape[:2]; yy,xx=np.mgrid[0:H,0:W]
    r=np.sqrt(((xx-cx)/ERX)**2+((yy-cy)/ERY)**2)
    side=(r>1.06)&(r<1.5)&(np.abs(yy-cy)<=ERY*0.8)
    a[side]=0
    Image.fromarray(a.astype(np.uint8)).save(path); return True,round(bad,2)
if __name__=='__main__':
    ok=skip=0
    for p in sorted(glob.glob(sys.argv[1]+'/*/south/*.png')):
        r,b=fix_frame(p)
        if r: ok+=1
        else: skip+=1; print('건너뜀',p.split('/')[-3:],b)
    print('고침',ok,'건너뜀',skip)
