"""역참 배경 위 탑승~출발: 테오가 여관 문을 열고 나와 -> 길로 내려와 -> 마부에게 꾸벅 인사·모자 답례
-> 마차 뒤로 걸어가 바퀴 사이로 다리 -> 사다리로 올라 사라짐 -> 출렁 -> 출발해 화면 밖으로. 2026-12-04"""
import sys; sys.path.insert(0,'/home/claude/pack_tools')
import station_layout as L
import coach_compose as cc
from PIL import Image
ST='/home/claude/fantasy/assets/backgrounds/station/'
inns={k:Image.open(ST+f).convert('RGBA') for k,f in (('closed','station_inn.png'),('half','station_inn_door_half.png'),('open','station_inn_door_open.png'))}
inns={k:v.resize((v.width*2,v.height*2),Image.NEAREST) for k,v in inns.items()}
R='/home/claude/fantasy/assets/vehicles/stagecoach/coach_v4_200/roll_east_fixed/'
roll=[Image.open(R+f'roll_e_{i:02d}.png') for i in range(9)]
rest=[Image.open(f'/home/claude/horse_anim/rest_e2_{i:02d}.png').convert('RGBA') for i in range(9)]
run=[]
for i in range(8):
    c=Image.new('RGBA',(160,160),(0,0,0,0)); c.alpha_composite(Image.open(f'/home/claude/horse_anim/run2_{i:02d}.png').convert('RGBA'),(0,0)); run.append(c)
P='/home/claude/fantasy/assets/characters_pixellab/coachman/sit_x125/'
drv=[Image.open(P+f'sit_east_{i}.png') for i in (0,1)]; tip=[Image.open(P+f'tiphat_east_{i}.png') for i in range(5)]
T='/home/claude/teo8/sprites/c01/teo/'
def tl(n,k): return [Image.open(T+f'{n}_{i:02d}.png').convert('RGBA') for i in range(1,k+1)]
walkR=tl('walk_right',8); walkD=tl('walk_down',8); idleR=tl('idle_right',7); idleD=tl('idle_down',7)
bowA=Image.open(T+'crouch_right_02.png').convert('RGBA'); bowB=Image.open(T+'pickup_right_02.png').convert('RGBA')
climb=[Image.open(f'/home/claude/coach_v4/climb_{i:02d}.png') for i in range(9)]
cc.find_bit(rest[0])
CX,CY=L.COACH_X,L.COACH_Y
GROUND=CY+162; LANE=GROUND-12          # 마차 뒤쪽 줄 (테오 발)
DOOR_X=16+2*88; DOOR_FEET=316          # 여관 문 가운데, 문턱
G=L.ground(); L.paddock_ground(G); L.rocks(G)
frames=[];dur=[];t=[0];DRV=[None];DOOR=['closed']
def add(teo=None,tpos=None,ri=0,horse=None,cx=CX,dy=0,ms=100):
    S=G.copy()
    for c in range(L.PC): S.alpha_composite(L.FH,(L.PX+c*64,L.BACK))
    S.alpha_composite(inns[DOOR[0]],(16,336-inns['closed'].height))
    L.paddock_horses(S,t[0]); L.front_layer(S)
    if teo is not None: S.alpha_composite(teo,tpos)
    d=DRV[0] if DRV[0] is not None else drv[(t[0]//4)%2]
    h=horse if horse is not None else rest[t[0]%9]
    S.alpha_composite(cc.compose(roll[ri],h,d,dy=dy),(cx,CY))
    frames.append(S); dur.append(ms); t[0]+=1
def at(im,x,feet,ax=48,ay=79): return (im,(x-ax,feet-ay))
# 0 잠깐 정지
for _ in range(4): add(ms=200)
# 1 문 열림 (닫힘 -> 반 -> 열림)
DOOR[0]='half'; add(ms=120); DOOR[0]='open'; add(ms=200)
# 2 테오가 문에서 나와 아래로 걸어 내려옴 (문이 뒤에서 닫힘)
y=DOOR_FEET; i=0
while y<LANE:
    add(*at(walkD[i%8],DOOR_X,y)); y+=3; i+=1
    if i==6: DOOR[0]='half'
    if i==8: DOOR[0]='closed'
DOOR[0]='closed'
# 3 오른쪽으로 걸어 마차 뒤 근처, 마부가 보이는 자리에서 멈춤
x=DOOR_X; STOP=CX-14
while x<STOP: add(*at(walkR[i%8],x,LANE)); x+=4; i+=1
# 4 꾸벅 인사 -> 마부 모자 답례
for k in range(3): add(*at(idleR[k],x,LANE),ms=150)
add(*at(bowA,x,LANE),ms=150); add(*at(bowB,x,LANE),ms=550); add(*at(bowA,x,LANE),ms=150)
for j,ms in zip([0,1,2,3,4,3,2,1,0],[120,120,150,150,500,150,120,120,120]):
    DRV[0]=tip[j]; add(*at(idleR[j%7],x,LANE),ms=ms)
DRV[0]=None
for k in range(3,6): add(*at(idleR[k],x,LANE),ms=150)
# 5 마차 뒤로 걸어 들어가 문 자리까지 (바퀴 사이로 다리)
DOORC=CX+72
while x<DOORC: add(*at(walkR[i%8],x,LANE)); x+=4; i+=1
# 6 사다리 오르기 (20px만)
for k in range(3): add(*at(climb[k],DOORC,LANE,42,71),ms=160)
yy=0
for k in [3,4,5,6,7,8,3,4,5,6]: yy+=2; add(*at(climb[k],DOORC,int(LANE-yy),42,71),ms=130)
# 7 출렁, 잠시 대기, 출발
add(dy=1,ms=120)
for _ in range(5): add(ms=200)
cx=float(CX); v=0.6; k=0; ph=0.0
while cx<L.W+10:
    dy=roll[k%9].getbbox()[1]-roll[0].getbbox()[1]
    add(ri=k%9,horse=run[int(ph)%8],cx=int(cx),dy=max(-1,min(1,dy)))
    cx+=v; ph+=min(1.0,0.35+v/5); v=min(v+0.5,7); k+=1
for _ in range(6): add(cx=L.W+80,ms=200)
Q=[f.convert('RGB').quantize(colors=230,method=Image.MEDIANCUT) for f in frames]
Q[0].save('/home/claude/c01_review/station_boarding.gif',save_all=True,append_images=Q[1:],duration=dur,loop=0,optimize=True)
for n,i in (('a',8),('b',30),('c',60),('d',95)): frames[min(i,len(frames)-1)].save(f'/tmp/sb_{n}.png')
print(len(frames))
