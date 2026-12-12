# 망자 하몬 '걸어 나가서 잡기' (동쪽): 걷기 1주기로 앞으로 다가간 뒤 두 팔 들어 앉으며 잡기
# 입력: 걷기 gif, 잡기 gif.  빨간 눈은 걷기 프레임에도 덧칠
import sys
from PIL import Image
walk,grab,out=sys.argv[1:4]
R=(236,40,32,255); L=(255,150,120,255)
def eyes(f):
    px=f.load()
    g=lambda a,b:'%02x%02x%02x'%px[a,b][:3] if px[a,b][3] else '-'
    for y in range(1,60):
        for x in range(1,80):
            if g(x-1,y)=='2e2a2b' and g(x+2,y)=='2e2a2b' and g(x,y-1)=='4a4648' and g(x+1,y-1)=='4a4648':
                px[x,y]=L; px[x+1,y]=R; px[x,y+1]=R
    return f
W=Image.open(walk); WF=[]
for i in range(W.n_frames): W.seek(i); WF.append(eyes(W.convert('RGBA')))
import os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from harmon_staff import ground_staff
DROP=32   # 팔을 드는 순간 지팡이가 공격 방향 뒤쪽 1m(32px)에 바로 나타남 (날아가는 그림 없음)
gdir=os.path.dirname(out)
GF=[Image.open(f'{gdir}/harmon_grab_east_{i}.png').convert('RGBA') for i in range(9)]
STEP=4
seq=[]  # (img, x offset, ms)   사용자 지정: 걷기 1~5번째 프레임 → 잡기 3번째 프레임부터
seq.append((WF[0],0,250))                       # 발견: 빨간 눈으로 멈춰 봄
for i in range(1,5): seq.append((WF[i],STEP*i,100))   # 걸어 나감 (16px = 0.5m)
X=STEP*4
seq+= [(GF[2],X,110),(GF[3],X+1,110),(GF[4],X+2,450),   # 지팡이 젖힘, 두 팔 듦 → 예고 멈춤
       (GF[5],X+6,90)]                                   # 덮치며 앉아 잡기 (4번째 프레임)
BF=[Image.open(f'{gdir}/harmon_bite_east_{i}.png').convert('RGBA') for i in range(4)]
for r in range(2): seq+=[(BF[1],X+6,70),(BF[2],X+6,110),(BF[3],X+6,70),(BF[0],X+6,150)]   # 몸은 멈추고 머리만: 물기 x2 (사용자 지정)
seq+=[(GF[7],X+8,350),(GF[8],X+8,400)]   # 놓고 앉은 채 빈틈 → 일어남 (지팡이 없음: 이어서 뒤의 지팡이를 주우러 감)
PAD=10
CW=84+X+12+PAD
fr=[];du=[]; staff_x=None
for k,(im,x,ms) in enumerate(seq):
    b=Image.new('RGBA',(CW,84),(60,72,52,255))
    if im is GF[3] and staff_x is None: staff_x=x+40-DROP-30   # 발 중심(캔버스 x40)에서 뒤로 1m, 지팡이 길이 30
    if staff_x is not None: ground_staff(b,staff_x+PAD,71)
    b.alpha_composite(im,(x+PAD,0))
    fr.append(b.resize((CW*4,336),Image.NEAREST).convert('RGB')); du.append(ms)
fr[0].save(out,save_all=True,append_images=fr[1:],duration=du,loop=0)
for i,f in enumerate(WF): f.save(f'{gdir}/harmon_walk_redeye_east_{i}.png')
print('total ms',sum(du),'advance px',X+8)
