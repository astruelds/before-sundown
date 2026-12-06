"""역마차 탑승~출발 미리보기 (동쪽). 2026-12-04"""
import sys; sys.path.insert(0,'/home/claude/pack_tools')
import coach_compose as cc
from PIL import Image
R='/home/claude/fantasy/assets/vehicles/stagecoach/coach_v4_200/roll_east_fixed/'
roll=[Image.open(R+f'roll_e_{i:02d}.png') for i in range(9)]
rest=[Image.open(f'/home/claude/horse_anim/rest_e2_{i:02d}.png').convert('RGBA') for i in range(9)]
run=[]
for i in range(8):
    c=Image.new('RGBA',(160,160),(0,0,0,0)); c.alpha_composite(Image.open(f'/home/claude/horse_anim/run2_{i:02d}.png').convert('RGBA'),(0,0)); run.append(c)
P='/home/claude/fantasy/assets/characters_pixellab/coachman/sit_x125/'
drv=[Image.open(P+f'sit_east_{i}.png') for i in (0,1)]
walk=[Image.open(f'/home/claude/teo8/sprites/c01/teo/walk_right_{i:02d}.png').convert('RGBA') for i in range(1,9)]
climb=[Image.open(f'/home/claude/coach_v4/climb_{i:02d}.png') for i in range(9)]
BGIMG=Image.open('/home/claude/fantasy/assets/backgrounds/station/station_scene_mock_bg.png').convert('RGBA')
OY=236; INNDOOR=240
SW,SH=800,448; CX=420; FEET=150+OY; DOORX=CX+72; BG=(96,122,72,255)
cc.find_bit(rest[0])
frames=[];dur=[];t=[0]
tip=[Image.open(P+f'tiphat_east_{i}.png') for i in range(5)]
DRV=[None]
def add(teo,tpos,ri,horse,cx,dy=0,ms=100):
    S=BGIMG.copy()
    if teo is not None: S.alpha_composite(teo,tpos)
    d=DRV[0] if DRV[0] is not None else drv[(t[0]//4)%2]
    S.alpha_composite(cc.compose(roll[ri],horse,d,dy=dy),(cx,OY))
    frames.append(S); dur.append(ms); t[0]+=1
T='/home/claude/teo8/sprites/c01/teo/'
idleR=[Image.open(T+f'idle_right_{i:02d}.png').convert('RGBA') for i in range(1,8)]
bowA=Image.open(T+'crouch_right_02.png').convert('RGBA'); bowB=Image.open(T+'pickup_right_02.png').convert('RGBA')
x=INNDOOR;i=0   # 여관 문에서 나와 걸어감
STOP=CX-26   # 마차 뒤로 들어가기 전, 마부가 보이는 자리에서 멈춤
while x<STOP: add(walk[i%8],(x-48,FEET-79),0,rest[t[0]%9],CX); x+=3; i+=1
# 테오 꾸벅 인사 -> 마부 모자 인사로 답례
for k in range(3): add(idleR[k],(x-48,FEET-79),0,rest[t[0]%9],CX,ms=150)
add(bowA,(x-48,FEET-79),0,rest[t[0]%9],CX,ms=150)
add(bowB,(x-48,FEET-79),0,rest[t[0]%9],CX,ms=550)
add(bowA,(x-48,FEET-79),0,rest[t[0]%9],CX,ms=150)
for j,ms in zip([0,1,2,3,4,3,2,1,0],[120,120,150,150,500,150,120,120,120]):
    DRV[0]=tip[j]; add(idleR[j%7],(x-48,FEET-79),0,rest[t[0]%9],CX,ms=ms)
DRV[0]=None
for k in range(3,6): add(idleR[k],(x-48,FEET-79),0,rest[t[0]%9],CX,ms=150)
while x<DOORX: add(walk[i%8],(x-48,FEET-79),0,rest[t[0]%9],CX); x+=3; i+=1
for k in range(3): add(climb[k],(DOORX-42,FEET-71),0,rest[t[0]%9],CX,ms=160)
y=0
for k in [3,4,5,6,7,8,3,4,5,6]: y+=2; add(climb[k],(DOORX-42,int(FEET-71-y)),0,rest[t[0]%9],CX,ms=130)
add(None,None,0,rest[t[0]%9],CX,1,120)
for _ in range(5): add(None,None,0,rest[t[0]%9],CX,0,200)
cx=CX; v=0.6; k=0; ph=0.0
while cx<SW+10:
    dy=roll[k%9].getbbox()[1]-roll[0].getbbox()[1]
    add(None,None,k%9,run[int(ph)%8],int(cx),max(-1,min(1,dy)),100)
    cx+=v; ph+=min(1.0,0.35+v/5); v=min(v+0.3,4.5); k+=1
for _ in range(4): add(None,None,0,rest[0],SW+60,0,150)
big=[f.convert('RGB').quantize(colors=160,method=Image.MEDIANCUT) for f in frames]
big[0].save('/home/claude/c01_review/station_departure.gif',save_all=True,append_images=big[1:],duration=dur,loop=0,optimize=True)
frames[60].crop((40,0,340,180)).resize((600,360),Image.NEAREST).save('/tmp/dep_still.png')
print(len(frames))
