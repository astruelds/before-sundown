"""HUD 전체 미리보기 (FHD). python3 hud_mock_bottom.py BASE CLEAN OUT
BASE = 키 안내 줄과 올린 대화창이 있는 장면(ui_minimal_mock.png), CLEAN = HUD 없는 같은 장면(dialog_preview_1920.png).
바탕 진하기(2026-12-07): 상태창 70%, 소모품 퀵슬롯 70%, 가방·톱니바퀴 50%, 방패·무기·7~9 70%."""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
BASE,CLEAN,OUT=sys.argv[1],sys.argv[2],sys.argv[3]
A_STATUS,A_ITEMS,A_TOPBTN,A_GEAR=round(255*.7),round(255*.7),round(255*.5),round(255*.7)
V=Image.open(BASE).convert('RGBA'); C=Image.open(CLEAN).convert('RGBA')
R0='assets/ui/'
def up(im,k=1.5): return im.resize((int(im.width*k),int(im.height*k)),Image.NEAREST)
def with_alpha(path,alpha,src=102):
    a=np.array(Image.open(path).convert('RGBA')); a[...,3][a[...,3]==src]=alpha; return Image.fromarray(a)
# 위 HUD 자리는 깨끗한 장면으로 되돌린 뒤 다시 얹는다 (NEW 배지는 옛 미리보기에서 떼어 옴)
old=C.copy(); old.alpha_composite(up(with_alpha(R0+'hud_buttons/btn_bag_normal.png',255)),(1758,24))
diff=(np.abs(np.array(V,int)-np.array(old,int)).sum(2)>12)
badge=V.copy(); bm=np.zeros(diff.shape,bool); bm[10:42,1785:1840]=diff[10:42,1785:1840]
for box in [(0,0,600,220),(1700,0,1920,110)]: V.paste(C.crop(box),box[:2])
# 상태창: 남색 바탕(20,24,44)만 70%
sp=np.array(Image.open(R0+'hud_status_panel.png').convert('RGBA'))
navy=(sp[...,0]==20)&(sp[...,1]==24)&(sp[...,2]==44)&(sp[...,3]==255); sp[...,3][navy]=A_STATUS
V.alpha_composite(up(Image.fromarray(sp)),(24,24))
V.alpha_composite(up(with_alpha(R0+'hud_buttons/btn_bag_normal.png',A_TOPBTN)),(1758,24))
V.alpha_composite(up(with_alpha(R0+'hud_buttons/btn_gear_normal.png',A_TOPBTN)),(1833,24))
va=np.array(V); va[bm]=np.array(badge)[bm]; V=Image.fromarray(va)
d=ImageDraw.Draw(V)
B='/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'; M='/usr/share/fonts/opentype/noto/NotoSansCJK-Medium.ttc'
fk=ImageFont.truetype(B,18); fd=ImageFont.truetype(M,18); fq=ImageFont.truetype(B,18); fn=ImageFont.truetype(B,20); fs=ImageFont.truetype(M,15)
# 1) 키 안내 줄: 글자 없는 왼쪽 띠를 이어 붙여 바탕을 새로 깐다
Y0,Y1=1025,1072; strip=V.crop((0,Y0,36,Y1))
for x in range(0,1920,36): V.alpha_composite(strip,(x,Y0))
CAP_BG=(46,54,84); CAP_LINE=(192,152,117); CAP_TX=(250,236,190); DESC=(236,232,220)
CY0,CY1=1034,1062
def cap(x,t):
    w=max(29,int(d.textlength(t,font=fk))+20)
    d.rounded_rectangle((x,CY0,x+w-1,CY1),radius=4,fill=CAP_BG,outline=CAP_LINE)
    d.text((x+w/2,(CY0+CY1)/2),t,font=fk,fill=CAP_TX,anchor='mm'); return x+w
ITEMS=[(['W','A','S','D'],'이동'),(['Space'],'구르기'),(['좌클릭'],'공격'),(['우클릭'],'막기'),(['G'],'말 걸기'),(['Tab'],'가방'),(['Esc'],'설정')]
x=40
for keys,desc in ITEMS:
    for i,k in enumerate(keys):
        x=cap(x,k)+(4 if i<len(keys)-1 else 0)
    x+=10; d.text((x,(CY0+CY1)/2),desc,font=fd,fill=DESC,anchor='lm'); x+=int(d.textlength(desc,font=fd))+40
bar_end=x-40
# 2) 퀵슬롯: 소모품 1~4 | 지금 든 장비 5·6 | 바꿔 들 장비 7~9
R='assets/ui/'
FI=up(with_alpha(R+'hud_buttons/btn_frame_normal.png',A_ITEMS)); F=up(with_alpha(R+'hud_buttons/btn_frame_normal.png',A_GEAR)); FA=up(with_alpha(R+'hud_buttons/btn_frame_hover.png',A_GEAR))
bread=up(Image.open(R+'hud_status/icon_bread.png').convert('RGBA'))
gap,G=8,24
def slot(k,x,y,active=False,show_key=True,frame=None):
    V.alpha_composite(frame or (FA if active else F),(x,y))
    if k=='1':
        V.alpha_composite(bread,(x+(F.width-bread.width)//2,y+(F.height-bread.height)//2))
        d.text((x+F.width-8,y+F.height-6),'3',font=fn,fill=(255,240,220),anchor='rs',stroke_width=2,stroke_fill=(14,16,30))
    if k in label: d.text((x+F.width/2,y+F.height/2+6),label[k],font=fs,fill=(230,220,200),anchor='mm')
    if show_key: d.text((x+8,y+5),k,font=fq,fill=(250,226,150),stroke_width=2,stroke_fill=(14,16,30))
label={'5':'방패','6':'무기','7':'대검','8':'횃불'}
# 소모품 1~4: 상태창 오른쪽, 윗변 맞춤 (상태창 24..540 x 24..186)
x=540+12; y=24  # 상태창 윗변(y=24)과 같은 높이
for k in '1234': slot(k,x,y,frame=FI); x+=F.width+gap
# 장비 5·6(지금 든 것, 키 없음) | 7~9: 오른쪽 아래
W=5*F.width+3*gap+G; x=1920-24-W; qs_start=x; y0=1080-8-F.height
for k in ['5','6',None,'7','8','9']:
    if k is None: x+=G-gap; continue
    slot(k,x,y0,active=k in '56',show_key=k not in '56'); x+=F.width+gap
print('bar_end',bar_end,'quickslot_start',qs_start)
V.convert('RGB').save(OUT)
