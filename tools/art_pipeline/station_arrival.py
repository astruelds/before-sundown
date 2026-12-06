"""역마차 도착~하차 미리보기 (동쪽). 도착하면 말이 숨차며 땀 흘림(breath), 테오는 탈 때의 반대로 내려와 뒤(왼쪽)로 걸어 나감. 2026-12-04"""
import sys; sys.path.insert(0,'/home/claude/pack_tools')
import coach_compose as cc
from PIL import Image
R='/home/claude/fantasy/assets/vehicles/stagecoach/coach_v4_200/roll_east_fixed/'
roll=[Image.open(R+f'roll_e_{i:02d}.png') for i in range(9)]
rest0=Image.open('/home/claude/horse_anim/rest_e2_00.png').convert('RGBA')
def pad(p,off):
    c=Image.new('RGBA',(160,160),(0,0,0,0)); c.alpha_composite(Image.open(p).convert('RGBA'),off); return c
run=[pad(f'/home/claude/horse_anim/run2_{i:02d}.png',(0,0)) for i in range(8)]
breath=[pad(f'/home/claude/horse_anim/breath_{i:02d}.png',(2,2)) for i in range(8)]
P='/home/claude/fantasy/assets/characters_pixellab/coachman/sit_x125/'
drv=[Image.open(P+f'sit_east_{i}.png') for i in (0,1)]
walkL=[Image.open(f'/home/claude/teo8/sprites/c01/teo/walk_right_{i:02d}.png').convert('RGBA').transpose(Image.FLIP_LEFT_RIGHT) for i in range(1,9)]
climb=[Image.open(f'/home/claude/coach_v4/climb_{i:02d}.png') for i in range(9)]
BGIMG=Image.open('/home/claude/fantasy/assets/backgrounds/station/station_scene_mock_bg.png').convert('RGBA')
OY=236; INNDOOR=240
SW,SH=800,448; CX=420; FEET=150+OY; DOORX=CX+72; BG=(96,122,72,255)
cc.find_bit(rest0)
frames=[];dur=[];t=[0]
tip=[Image.open(P+f'tiphat_east_{i}.png') for i in range(5)]
DRV=[None]   # 마부 프레임을 잠깐 바꿀 때
def add(teo,tpos,ri,horse,cx,dy=0,ms=100):
    S=BGIMG.copy()
    if teo is not None: S.alpha_composite(teo,tpos)
    d=DRV[0] if DRV[0] is not None else drv[(t[0]//4)%2]
    S.alpha_composite(cc.compose(roll[ri],horse,d,dy=dy),(cx,OY))
    frames.append(S); dur.append(ms); t[0]+=1
# 1 왼쪽에서 달려 들어와 점점 느려지며 멈춤
cx=-300.0; k=0; ph=0.0
while cx<CX:
    rem=CX-cx; v=max(0.6,min(4.5,rem*0.06))
    dy=roll[k%9].getbbox()[1]-roll[0].getbbox()[1]
    add(None,None,k%9,run[int(ph)%8],int(cx),max(-1,min(1,dy)),100)
    cx+=v; ph+=min(1.0,0.35+v/5); k+=1
# 2 멈춤: 차체 출렁, 말은 숨차며 땀 (breath 반복)
b=[0]
def hb(): b[0]+=1; return breath[(b[0]//2)%8]
add(None,None,0,hb(),CX,1,120)
for _ in range(8): add(None,None,0,hb(),CX,0,150)
# 3 테오 하차: 사다리 오르기를 거꾸로 (20px 위 -> 땅)
seq=[6,5,4,3,8,7,6,5,4,3]; y=20
for kk in seq: add(climb[kk],(DOORX-42,int(FEET-71-y)),0,hb(),CX,ms=130); y-=2
add(None,None,0,hb(),CX,1,100)   # 내릴 때도 1px 출렁 (테오는 땅에 닿는 순간)
for kk in (2,1,0): add(climb[kk],(DOORX-42,FEET-71),0,hb(),CX,ms=160)
# 4 뒤(왼쪽)로 걸어 나감 - 바퀴 사이로 다리
T='/home/claude/teo8/sprites/c01/teo/'
idleR=[Image.open(T+f'idle_right_{i:02d}.png').convert('RGBA') for i in range(1,8)]
bowA=Image.open(T+'crouch_right_02.png').convert('RGBA')   # 고개 살짝 숙임
bowB=Image.open(T+'pickup_right_02.png').convert('RGBA')   # 몸을 앞으로 숙임
STOP=CX-26          # 마차 뒤를 완전히 벗어난 자리
x=DOORX; i=0
while x>STOP: add(walkL[i%8],(x-47,FEET-79),0,hb(),CX,ms=100); x-=3; i+=1
# 돌아서서 마부 아저씨께 인사 (꾸벅)
for k in range(4): add(idleR[k],(x-48,FEET-79),0,hb(),CX,ms=150)
add(bowA,(x-48,FEET-79),0,hb(),CX,ms=150)
add(bowB,(x-48,FEET-79),0,hb(),CX,ms=550)
add(bowA,(x-48,FEET-79),0,hb(),CX,ms=150)
# 마부 아저씨가 모자에 손을 대며 답례 (테오는 서서 바라봄)
for j,ms in zip([0,1,2,3,4,3,2,1,0],[120,120,150,150,500,150,120,120,120]):
    DRV[0]=tip[j]; add(idleR[j%7],(x-48,FEET-79),0,hb(),CX,ms=ms)
DRV[0]=None
for k in range(4,7): add(idleR[k],(x-48,FEET-79),0,hb(),CX,ms=180)
# 다시 돌아서 왼쪽으로 걸어감
while x>INNDOOR: add(walkL[i%8],(x-47,FEET-79),0,hb(),CX,ms=100); x-=3; i+=1
for _ in range(6): add(None,None,0,hb(),CX,0,150)
big=[f.convert('RGB').quantize(colors=160,method=Image.MEDIANCUT) for f in frames]
big[0].save('/home/claude/c01_review/station_arrival.gif',save_all=True,append_images=big[1:],duration=dur,loop=0,optimize=True)
print(len(frames))
for n,i in (('a',len(frames)//4),('b',len(frames)//2),('c',len(frames)*3//4)): frames[i].save(f'/tmp/arr_{n}.png')
