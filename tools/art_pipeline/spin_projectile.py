"""무기 던지기 공통 회전체 (2026-12-08): 무기마다 따로 그리지 않고, 빙글빙글 도는 쇠빛 소용돌이 하나를 모든 던진 무기에 쓴다.
나선 팔 3개(밝은 → 어두운 쇠색) + 바깥 끊어진 바람 줄. 6프레임에 한 바퀴(60°씩). 공통 색 쇠 6색만.
사용: python3 spin_projectile.py [지름px=30]"""
import sys, math, os
from PIL import Image
OUT='/home/claude/fantasy/assets/fx/throw'
H=lambda s: tuple(int(s[i:i+2],16) for i in (1,3,5))
COL=[H('#eeeeea'),H('#c8c6c2'),H('#9a9693'),H('#6e6a6a'),H('#4a4648')]
def frame(D,rot):
    im=Image.new('RGBA',(D,D)); px=im.load(); c=(D-1)/2; R=D/2-1
    for y in range(D):
        for x in range(D):
            dx,dy=x-c,y-c; r=math.hypot(dx,dy)
            if r>R or r<1.2: continue
            a=math.atan2(dy,dx)-rot
            # 로그 나선: 반지름이 커질수록 각도가 밀림
            th=(a+ math.log(r+1)*2.6)%(2*math.pi/3)        # 팔 3개
            band=th/(2*math.pi/3)                          # 0~1, 팔 안에서의 위치
            t=r/R
            if band<0.42:
                k=band/0.42                                # 0 = 팔 앞쪽(밝음)
                idx=min(4,int(k*3+t*2))
                alpha=255 if t<0.85 else int(255*(1-(t-0.85)/0.15))
                if t>0.7 and int(r*3+a*7)%5==0: continue    # 바깥쪽은 끊어진 바람 줄
                px[x,y]=COL[idx]+(alpha,)
    # 가운데 작은 쇠 덩이
    for y in range(D):
        for x in range(D):
            if math.hypot(x-c,y-c)<=1.6: px[x,y]=COL[0]+(255,)
    return im
if __name__=='__main__':
    D=int(sys.argv[1]) if len(sys.argv)>1 else 30; os.makedirs(OUT,exist_ok=True)
    for i in range(6): frame(D,i*math.pi/3/1).save(f'{OUT}/spin_{i:02d}.png')
    print('ok',D)
