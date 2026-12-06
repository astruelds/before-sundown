"""(공통 머리) 역참 배경 위 탑승~출발: 테오가 여관 문을 열고 나와 -> 길로 내려와 -> 마부에게 꾸벅 인사·모자 답례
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
walkU=tl('walk_up',8)
walkL=[im.transpose(Image.FLIP_LEFT_RIGHT) for im in walkR]
breath=[]
for i in range(8):
    c=Image.new('RGBA',(160,160),(0,0,0,0)); c.alpha_composite(Image.open(f'/home/claude/horse_anim/breath_{i:02d}.png').convert('RGBA'),(2,2)); breath.append(c)
b=[0]
def hb(): b[0]+=1; return breath[(b[0]//2)%8]
# 1 서쪽(왼쪽) 화면 밖에서 달려 들어와 출발 위치에서 멈춤
cx=-300.0; k=0; ph=0.0
while cx<CX:
    rem=CX-cx; v=max(0.8,min(7,rem*0.08))
    dy=roll[k%9].getbbox()[1]-roll[0].getbbox()[1]
    add(ri=k%9,horse=run[int(ph)%8],cx=int(cx),dy=max(-1,min(1,dy)))
    cx+=v; ph+=min(1.0,0.35+v/5); k+=1
# 2 멈춤: 출렁, 말은 숨차며 땀
add(horse=hb(),dy=1,ms=120)
for _ in range(8): add(horse=hb(),ms=150)
# 3 테오 하차: 사다리 거꾸로
DOORC=CX+72; yy=20
for kk in [6,5,4,3,8,7,6,5,4,3]: add(*at(climb[kk],DOORC,int(LANE-yy),42,71),horse=hb(),ms=130); yy-=2
add(horse=hb(),dy=1,ms=100)
for kk in (2,1,0): add(*at(climb[kk],DOORC,LANE,42,71),horse=hb(),ms=160)
# 4 마차 뒤에서 왼쪽으로 걸어 나와 돌아서서 인사 -> 모자 답례
x=DOORC; i=0; STOP=CX-14
while x>STOP: add(*at(walkL[i%8],x,LANE,47),horse=hb()); x-=4; i+=1
for k in range(4): add(*at(idleR[k],x,LANE),horse=hb(),ms=150)
add(*at(bowA,x,LANE),horse=hb(),ms=150); add(*at(bowB,x,LANE),horse=hb(),ms=550); add(*at(bowA,x,LANE),horse=hb(),ms=150)
for j,ms in zip([0,1,2,3,4,3,2,1,0],[120,120,150,150,500,150,120,120,120]):
    DRV[0]=tip[j]; add(*at(idleR[j%7],x,LANE),horse=hb(),ms=ms)
DRV[0]=None
for k in range(4,7): add(*at(idleR[k],x,LANE),horse=hb(),ms=180)
# 5 여관 문 앞까지 왼쪽으로 걸어감
while x>DOOR_X: add(*at(walkL[i%8],x,LANE,47),horse=hb()); x-=4; i+=1
x=DOOR_X
# 6 문으로 올라가며 문이 열리고, 들어가면 닫힘
y=LANE; n=0
while y>DOOR_FEET:
    if n==2: DOOR[0]='half'
    if n==4: DOOR[0]='open'
    add(*at(walkU[i%8],x,y),horse=hb()); y-=3; i+=1; n+=1
add(horse=hb(),ms=200); DOOR[0]='half'; add(horse=hb(),ms=120); DOOR[0]='closed'
for _ in range(8): add(horse=hb(),ms=200)
Q=[f.convert('RGB').quantize(colors=230,method=Image.MEDIANCUT) for f in frames]
Q[0].save('/home/claude/c01_review/station_arrival.gif',save_all=True,append_images=Q[1:],duration=dur,loop=0,optimize=True)
for nm,ix in (('a',30),('b',75),('c',120),('d',len(frames)-25)): frames[min(ix,len(frames)-1)].save(f'/tmp/sa_{nm}.png')
print(len(frames))
