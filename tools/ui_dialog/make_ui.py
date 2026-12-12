"""PixelLab 대화창 결과 -> 조각(9칸) + 1920x1080 미리보기. 2026-12-05"""
from PIL import Image, ImageDraw, ImageFont
import numpy as np, os
src=Image.open('src.png').convert('RGBA'); A=np.asarray(src).copy()
NAVY=(20,24,44,228)
OUT='out'; os.makedirs(OUT,exist_ok=True)
def recolor(arr,col):
    m=(arr[...,3]>0)&(arr[...,0]==col[0])&(arr[...,1]==col[1])&(arr[...,2]==col[2]); arr[m]=NAVY
# 1 얼굴 액자: 오른쪽 것(깨끗하게 떨어져 있음)을 기준으로
port=A[37:102,224:282].copy()
# 안쪽만 바꾼다 (외곽선도 같은 색이라 가운데에서 채우기로 안쪽만 찾음)
from scipy import ndimage
same=(port[...,3]>0)&(port[...,0]==27)&(port[...,1]==14)&(port[...,2]==14)
lab,_=ndimage.label(same); port[lab==lab[port.shape[0]//2,port.shape[1]//2]]=NAVY
P=Image.fromarray(port,'RGBA'); P=P.crop(P.getbbox()); P.save(f'{OUT}/portrait_frame.png')
# 2 대화 칸: 이름표와 겹친 윗변(열 78~121)을 다른 자리 윗변으로 덮고, 화살표 지우기
box=A[106:157,59:284].copy()
box[0:7,78-59:122-59]=A[106:113,140:184]
box[36:44,205:219]=(46,42,43,255)          # 오른쪽 아래 화살표 자리 -> 안쪽 색
recolor(box,(46,42,43))
B_old=Image.fromarray(box,'RGBA')
# 대화 칸 테두리를 얼굴 액자와 같은 두께·모양으로: 얼굴 액자를 9칸으로 늘려 만든다
B=None
# 3 이름표: 다시 그림 (외곽선·나무·금선·쇠 장식)
def tab(w=48,h=14):
    T=Image.new('RGBA',(w,h),(0,0,0,0)); d=ImageDraw.Draw(T)
    d.rounded_rectangle([0,0,w-1,h-1],radius=3,fill=(0x6c,0x42,0x34,255),outline=(0x1b,0x0e,0x0e,255))
    d.line([(3,1),(w-4,1)],fill=(0x90,0x5f,0x4b,255))            # 위 밝은 나뭇결
    d.line([(3,h-2),(w-4,h-2)],fill=(0x56,0x3a,0x33,255))        # 아래 그늘
    d.rounded_rectangle([2,2,w-3,h-3],radius=2,outline=(0x9a,0x6a,0x2e,255))   # 금선
    d.rectangle([4,4,w-5,h-5],fill=NAVY)
    for x in (2,w-4):                                            # 양 끝 쇠 장식
        d.rectangle([x,h//2-1,x+1,h//2],fill=(0x4a,0x46,0x48,255)); T.putpixel((x,h//2-1),(0x9a,0x96,0x93,255))
    return T
tab().save(f'{OUT}/name_tab.png')
# 4 다음 표시 화살표 (금색 ▼, 7x4)
# 원래(9x6)의 2배 = 18x12. 키우지 않고 다시 그려 외곽선 1px 유지
Ar=Image.new('RGBA',(18,12),(0,0,0,0)); d=ImageDraw.Draw(Ar)
d.polygon([(0,0),(17,0),(8,10)],fill=(0xe0,0xc0,0x70,255),outline=(0x1b,0x0e,0x0e,255))
d.line([(3,2),(14,2)],fill=(0xf4,0xe0,0xa0,255))
d.line([(9,8),(14,3)],fill=(0x9a,0x6a,0x2e,255))
Ar.save(f'{OUT}/next_arrow.png')
# 9칸 늘리기 (변은 타일 반복으로 나뭇결 유지)
def nine(img,w,h,m):
    l,t,r,b=m; W,H=img.size; o=Image.new('RGBA',(w,h),(0,0,0,0))
    def tile(src,box,dst):
        s=img.crop(box); dx0,dy0,dx1,dy1=dst
        for y in range(dy0,dy1,s.height):
            for x in range(dx0,dx1,s.width):
                o.alpha_composite(s.crop((0,0,min(s.width,dx1-x),min(s.height,dy1-y))),(x,y))
    cx,cy=W//2,H//2; k=2     # 변은 가운데 4px 띠만 반복 (변 중간의 작은 무늬가 되풀이되지 않게)
    tile(img,(l,t,W-r,H-b),(l,t,w-r,h-b))
    tile(img,(cx-k,0,cx+k,t),(l,0,w-r,t)); tile(img,(cx-k,H-b,cx+k,H),(l,h-b,w-r,h))
    tile(img,(0,cy-k,l,cy+k),(0,t,l,h-b)); tile(img,(W-r,cy-k,W,cy+k),(w-r,t,w,h-b))
    for bx,dx in ((0,0),(W-r,w-r)):
        for by,dy in ((0,0),(H-b,h-b)): o.alpha_composite(img.crop((bx,by,bx+(l if bx==0 else r),by+(t if by==0 else b))),(dx,dy))
    return o
MB=(9,9,9,9); MP=(9,9,9,9)
B=nine(P,225,51,MP); B.save(f'{OUT}/text_box.png')
open(f'{OUT}/README.md','w').write(f"""# 대화창 조각 (PixelLab UI 344x192에서 잘라 정리, 2026-12-05)
| 파일 | 크기 | 9칸 여백 (왼,위,오,아래) | 비고 |
|---|---|---|---|
| text_box.png | {B.size[0]}x{B.size[1]} | {MB} | 대화 칸. 변은 타일 반복(Godot NinePatchRect axis_stretch = Tile) |
| portrait_frame.png | {P.size[0]}x{P.size[1]} | {MP} | 얼굴 액자. 왼쪽 것은 같은 그림을 그대로(또는 좌우 반전) |
| name_tab.png | 48x14 | (5,5,5,5) | 이름표. 다시 그림(외곽선·금선·쇠 장식) |
| next_arrow.png | 9x6 | - | 다음 대사 표시 ▼ (위아래로 1~2px 까딱) |
- 안쪽 색은 반투명 남색 (20,24,44, 알파 228)로 통일.
- 화면 배율: UI는 3배 (1920x1080에서 대화 칸 약 1600x264).
""")
# 미리보기
S=3
bg=Image.open('/home/claude/c01_review/station_day_mock.png').convert('RGBA')
bg=bg.resize((1920,int(bg.height*2.4)),Image.NEAREST)
V=Image.new('RGBA',(1920,1080),(0,0,0,255)); V.alpha_composite(bg.crop((0,0,1920,1080)),(0,0))
up=lambda im: im.resize((im.width*S,im.height*S),Image.NEAREST)
bw,bh=533,88; tb=up(nine(B,bw,bh,MB)); KEYBAR=64   # 아래 키 안내 줄 자리 (2026-12-07)
bx,by=(1920-tb.width)//2,1080-tb.height-40-KEYBAR
pf=up(nine(P,round(P.size[0]*1.5),round(P.size[1]*1.5),MP))   # 얼굴 액자 50% 크게 (9칸으로 늘림)

def face(path,box,scale):
    im=Image.open(path).convert('RGBA').crop(box); return im.resize((im.width*scale,im.height*scale),Image.NEAREST)
inner=(P.size[0]-14)*S, (P.size[1]-14)*S
tp=Image.open('/home/claude/ui_dialog/teo_portrait_70x83.png').convert('RGBA'); teo=tp.resize((tp.width*3,tp.height*3),Image.NEAREST)   # 고해상도 테오 그림에서 만든 얼굴 (70x83, 3배)
old=face('/home/claude/fantasy/assets/characters_pixellab/coachman/rotations/south.png',(14,0,50,34),6)
for (x,img,flip) in ((bx+60,teo,False),(bx+tb.width-60-pf.width,old,False)):
    GAP=3*3   # 액자와 대화 칸 사이 3px(3배 = 9px) 띄움
    y=by-pf.height-GAP
    V.alpha_composite(pf,(x,y))
    cx=x+(pf.width-img.width)//2; cy=y+pf.height-21-img.height
    # 액자 안쪽으로 잘라 넣기
    msk=Image.new('L',V.size,0); ImageDraw.Draw(msk).rectangle([x+21,y+21,x+pf.width-22,y+pf.height-22],fill=255)
    lay=Image.new('RGBA',V.size,(0,0,0,0)); lay.alpha_composite(img,(cx,cy)); lay.putalpha(Image.fromarray(np.minimum(np.asarray(lay.split()[3]),np.asarray(msk))))
    V.alpha_composite(lay)
V.alpha_composite(tb,(bx,by))
nt=up(nine(Image.open(f'{OUT}/name_tab.png'),67,28,(5,5,5,5)))   # 이름표: 높이 2배, 가로 1.2배
NX=bx+tb.width-60-pf.width-12-nt.width   # 말하는 사람(오른쪽 마부) 쪽
V.alpha_composite(nt,(NX,by-nt.height-9))   # 이름표도 같은 간격
ar=up(Ar); V.alpha_composite(ar,(bx+tb.width-ar.width-38,by+tb.height-ar.height-32))
d=ImageDraw.Draw(V)
f1=ImageFont.truetype('/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc',40); f2=ImageFont.truetype('/usr/share/fonts/opentype/noto/NotoSansCJK-Medium.ttc',34)
d.text((NX+nt.width//2,by-9-nt.height//2),'마부',font=f1,fill=(240,225,190),anchor='mm')
d.text((bx+56,by+52),'어디로 가시려오? 오크링까지는 은화 세 닢이오.\n해 지기 전에 닿으려면 지금 떠나야 하오.',font=f2,fill=(236,232,220),spacing=14)
V.convert('RGB').save('preview_1920.png')
V.convert('RGB').resize((960,540)).save('/tmp/prev_small.png')
print(B.size,P.size)
