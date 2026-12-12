"""타격 충격 표시 (2026-12-08). 타격 프레임 2장 중 **첫 장**에만 1장 그린다.
뾰족한 별(가운데 흰빛 → 노란 몸 → 끝 주황) + 작은 파편 4개. 치명타는 크고 붉은 테.
색: 공통 색 #fff8dc #f2c42e #ff9678 #ec2820 #1b0e0e."""
import math
from PIL import Image
OUT='/home/claude/fantasy/assets/fx/impact'
W_,Y,O,R,K=(255,248,220),(242,196,46),(255,150,120),(236,40,32),(27,14,14)
def star(size,spikes,r_out,r_in,crit=False,rot=0.0):
    S=size; im=Image.new('RGBA',(S,S)); px=im.load(); c=(S-1)/2
    def rad(a):   # 별 모양 반지름 (각도 a에서)
        seg=2*math.pi/spikes; t=((a-rot)%seg)/seg; t=abs(t-0.5)*2   # 1=뾰족한 끝, 0=골
        long=(spikes%2==0) and int(((a-rot)%(2*math.pi))/seg+0.5)%2==0
        ro=r_out*(1.0 if long else 0.62)
        return r_in+(ro-r_in)*(t**1.4)
    for y in range(S):
        for x in range(S):
            dx,dy=x-c,y-c; d=math.hypot(dx,dy); a=math.atan2(dy,dx); r=rad(a)
            if d<=r:
                k=d/max(r,1e-6)
                col=W_ if d<r_in*0.75 else (Y if k<0.8 else (R if crit else O))
                px[x,y]=col+(255,)
            elif d<=r+1.2:
                px[x,y]=K+(255,)
    # 파편 4개 (대각선)
    for i in range(4):
        a=rot+math.pi/4+i*math.pi/2; rr=r_out*1.05
        for dd in (0,1):
            x=int(round(c+math.cos(a)*(rr+dd))); y=int(round(c+math.sin(a)*(rr+dd)))
            if 0<=x<S and 0<=y<S: px[x,y]=(R if crit else Y)+(255,)
    return im
def main():
    star(25,8,11,4.6).save(f'{OUT}/impact.png')
    star(31,8,14,5.5,crit=True,rot=math.pi/8).save(f'{OUT}/impact_crit.png')
    star(33,10,15,6).save(f'{OUT}/impact_heavy.png')      # 도약 내려찍기 착지
    big=Image.new('RGBA',(8*40,40),(58,72,52,255))
    for i,n in enumerate(['impact','impact_crit','impact_heavy']):
        im=Image.open(f'{OUT}/{n}.png'); big.alpha_composite(im,(i*40+(40-im.width)//2,(40-im.height)//2))
    big.crop((0,0,120,40)).resize((600,200),Image.NEAREST).save(f'{OUT}/_preview.png')
if __name__=='__main__': main()
