# HUD 상태판: PixelLab 2배 판(344x98) → 절반 → (Godot에서 3배). 얼굴 전체가 원 안에, 레벨 육각형은 판 밖으로 튀어나오게
import sys, math, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0,'.')
from shrink_sprite import shrink
SRC,OUT=sys.argv[1],sys.argv[2]
src=Image.open(SRC).convert('RGBA'); P=src.crop(src.getbbox())
p=P.load(); W,H=P.size
NAVY=(20,24,44,228)
for y in range(H):
    for x in range(W):
        if p[x,y][3] and p[x,y][:3]==(0x2e,0x2a,0x2b): p[x,y]=NAVY
# 1) 원 아래쪽 작은 육각형 지우기: 원은 위아래 대칭이라 위쪽 픽셀로 채움
CX,CY=43,43
hexp=[(x,y) for y in range(58,H) for x in range(20,70) if p[x,y][:3]==(0xe0,0xc0,0x70)]   # 원 아래쪽의 작은 육각형만
hx0=min(x for x,_ in hexp)-1; hx1=max(x for x,_ in hexp)+1; hy0=min(y for _,y in hexp)-1; hy1=max(y for _,y in hexp)+1
for y in range(hy0,hy1+1):
    for x in range(hx0,hx1+1):
        my=2*CY-y
        if math.hypot(x-CX,y-CY)>32.5: p[x,y]=NAVY   # 원 밖은 판 바탕
        elif 0<=my<H: p[x,y]=p[x,my]
# 2) 절반으로 (팔레트 유지)
pal=np.array(sorted({c[:3] for c in P.get_flattened_data() if c[3]}),dtype=np.int32)
half=P.resize((W//2,H//2),Image.NEAREST)   # 판은 단순 격자라 NEAREST가 선을 지킴
hp=half.load(); w,h=half.size
# 3) 얼굴: 테오 대화 얼굴(70x83)을 원 안쪽 지름에 맞게 줄임 (머리 꼭대기~턱 전체)
cx,cy=CX/2,CY/2; R=14.5   # 반쪽 크기에서 원 안쪽 반지름
teo=Image.open('/home/claude/fantasy/assets/portraits/teo_dialog_70x83.png').convert('RGBA')
tpal=np.array(sorted({c[:3] for c in teo.get_flattened_data() if c[3]>200}),dtype=np.int32)
face=teo.crop((4,0,66,66))               # 머리 전체 + 목 조금
fs=shrink(face, (2*R)/62.0, tpal, tpal[tpal.sum(1).argmin()])
m=Image.new('L',fs.size,0); ImageDraw.Draw(m).ellipse([0,0,fs.width-1,fs.height-1],fill=255)
fl=Image.new('RGBA',fs.size,(0,0,0,0)); fl.paste(fs,(0,0),Image.composite(fs,fl,m).split()[3])
# 4) 캔버스를 왼쪽·아래로 넓혀 육각형이 판 밖으로 나오게
PADL,PADB=6,6
C=Image.new('RGBA',(w+PADL,h+PADB),(0,0,0,0)); C.alpha_composite(half,(PADL,0))
C.alpha_composite(fl,(int(PADL+cx-fs.width/2+0.5),int(cy-fs.height/2+0.5)))
# 레벨 육각형 (지름 18 → 화면 54): 판 왼쪽 아래 모서리에 걸쳐 밖으로
HX,HY,HR=PADL+5,h+PADB-9,9
d=ImageDraw.Draw(C)
hexpts=lambda r:[(HX+r*math.cos(math.radians(60*i+30)),HY+r*math.sin(math.radians(60*i+30))) for i in range(6)]
d.polygon(hexpts(HR+1),fill=(0x1b,0x0e,0x0e,255))
d.polygon(hexpts(HR),fill=(0x9a,0x6a,0x2e,255))
d.polygon(hexpts(HR-1),fill=(0xe0,0xc0,0x70,255))
d.polygon(hexpts(HR-2),fill=(0x6c,0x42,0x34,255))
d.polygon(hexpts(HR-3),fill=(20,24,44,255))
C.save(OUT)
print(C.size,'hex center',HX,HY)
