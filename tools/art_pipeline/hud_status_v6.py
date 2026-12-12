# HUD 상태판 v6 (2026-12-06): PixelLab 원본 해상도 그대로 (줄이지 않음). 화면 1.5배.
# 하트·빵·선물상자는 원본 해상도에 맞게 크게 다시 그림. 레벨 칸 안쪽 = 다른 창 바탕 남색, 숫자 밝게
import sys, glob, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0,'.')
from shrink_sprite import shrink
SRC,OUT,PREV=sys.argv[1:4]; SCALE=1.5
KEEP_GRAY='--gray' in sys.argv
LAYERS=None
for a in sys.argv:
    if a.startswith('--layers='): LAYERS=a.split('=',1)[1]   # 조각별 에셋 폴더
LAYOUT={}   # Godot용 자리표 (원본 344x108 좌표)
PIECES={}   # PixelLab 원본 회색 바탕 그대로 (남색으로 안 바꿈)
O=(0x1b,0x0e,0x0e,255); D=(0x1b,0x0e,0x0e)
NAVY=(0x2e,0x2a,0x2b,255) if KEEP_GRAY else (20,24,44,255)   # 판 바탕색 (레벨 칸 안쪽도 이 색)
src=Image.open(SRC).convert('RGBA'); img=src.crop(src.getbbox()); hp=img.load(); w,h=img.size
# 선물상자 칸(회색 네모 테두리 4a4648): 세로선 열·가로선 행으로 찾음 (판의 가로줄과 헷갈리지 않게)
_g=[(x,y) for y in range(int(h*0.5),h) for x in range(int(w*0.82),w-3) if hp[x,y][:3]==(0x4a,0x46,0x48)]
_cx={};_cy={}
for x,y in _g: _cx[x]=_cx.get(x,0)+1; _cy[y]=_cy.get(y,0)+1
_vc=[x for x,n in _cx.items() if n>=8]; SQ_X0,SQ_X1=min(_vc),max(_vc)
_vy=sorted({y for x,y in _g if x==SQ_X0})   # 세로선에서 가장 긴 연속 구간 (판 가로줄 한 점 제외)
_runs=[];_r=[_vy[0]]
for y in _vy[1:]:
    if y==_r[-1]+1: _r.append(y)
    else: _runs.append(_r); _r=[y]
_runs.append(_r); _r=max(_runs,key=len); SQ_Y0,SQ_Y1=_r[0],_r[-1]
box=[(x,y) for y in range(int(h*0.55),h) for x in range(int(w*0.31),w//2) if hp[x,y][:3] in [(0x9a,0x6a,0x2e),(0xe0,0xc0,0x70),(0xc0,0x98,0x75)]]
bx0,bx1=min(x for x,_ in box),max(x for x,_ in box); by0,by1=min(y for _,y in box),max(y for _,y in box)
NAV={(0x2e,0x2a,0x2b):(20,24,44,255),(0x4a,0x46,0x48):(32,38,62,255),(0x6e,0x6a,0x6a):(46,54,84,255)}   # 불투명 (반투명이면 뒤 배경이 비쳐 지저분함)
for y in range(h):
    for x in range(w):
        if not KEEP_GRAY and hp[x,y][3] and hp[x,y][:3] in NAV: hp[x,y]=NAV[hp[x,y][:3]]
cx0,cy0=(bx0+bx1)//2,(by0+by1)//2
face_px={(cx0,cy0)}; st=[(cx0,cy0)]
while st:
    x,y=st.pop()
    for a,b in((1,0),(-1,0),(0,1),(0,-1)):
        u,v=x+a,y+b
        if bx0<=u<=bx1 and by0<=v<=by1 and (u,v) not in face_px and hp[u,v][:3]==(0x9a,0x6a,0x2e): face_px.add((u,v)); st.append((u,v))
for x,y in face_px: hp[x,y]=NAVY
# 테두리에 남은 노란 점(왼쪽 위·아래)은 테두리 갈색으로 (사용자: 거슬림)
for y in range(by0-1,by1+2):
    for x in range(bx0-1,bx1+2):
        if (x,y) not in face_px and hp[x,y][:3]==(0x9a,0x6a,0x2e): hp[x,y]=(0x90,0x5f,0x4b,255)
fx_=[x for x,_ in face_px]; fy_=[y for _,y in face_px]
lv_center=((min(fx_)+max(fx_)+1)/2,(min(fy_)+max(fy_)+1)/2)   # 안쪽 면의 정중앙

# ---- 하트·빵·레벨 칸을 한 세로줄에: 얼굴 액자 오른쪽 끝과 공복 막대 왼쪽 끝 사이의 가운데 (사용자 지정)
BG={(20,24,44),(32,38,62),(46,54,84),(0x2e,0x2a,0x2b),(0x4a,0x46,0x48),(0x6e,0x6a,0x6a)}
isbg=lambda c: c[3]==0 or c[:3] in BG
_rows={}
for y in range(h):
    run=[x for x in range(w//3,w-4) if hp[x,y][3] and hp[x,y][:3]==D]
    if len(run)>80: _rows[y]=min(run)
_ys=sorted(_rows); _gr=[];_g=[_ys[0]]
for y in _ys[1:]:
    if y==_g[-1]+1: _g.append(y)
    else: _gr.append(_g); _g=[y]
_gr.append(_g); _gr=[g for g in _gr if len(g)>=4]
hu_mid=_gr[1][len(_gr[1])//2]; hu_left=_rows[hu_mid]
while hu_left>0 and not isbg(hp[hu_left-1,hu_mid]): hu_left-=1          # 막대 바깥 테두리까지
oct_right=max(x for y in range(int(h*0.15),int(h*0.85)) for x in range(int(w*0.05),int(w*0.3)) if not isbg(hp[x,y]) and x<bx0-3)
XC=(oct_right+1+hu_left)/2
# 레벨 칸 통째로 옮기기
_my=(by0+by1)//2; _mx=(bx0+bx1)//2   # 레벨 칸만 정확히 (옆 경험치 막대 끝을 같이 들고 가지 않게)
kx0=bx0
while kx0>0 and not isbg(hp[kx0-1,_my]): kx0-=1
kx1=bx1
while kx1<w-1 and not isbg(hp[kx1+1,_my]): kx1+=1
ky0=by0
while ky0>0 and not isbg(hp[_mx,ky0-1]): ky0-=1
ky1=by1
while ky1<h-1 and not isbg(hp[_mx,ky1+1]): ky1+=1
piece=img.crop((kx0,ky0,kx1+1,ky1+1)); dx=int(round(XC-lv_center[0]))   # 안쪽 면 가운데를 기준선에
ref_x=hu_left-3   # 같은 줄의 판 바탕 색을 빌려 빈 곳을 채움
for y in range(ky0,ky1+1):
    for x in range(kx0,kx1+1): hp[x,y]=hp[ref_x,y] if isbg(hp[ref_x,y]) else NAVY
img.alpha_composite(piece,(kx0+dx,ky0))
bx0+=dx; bx1+=dx; lv_center=(lv_center[0]+dx,lv_center[1])
def flood(sx,sy):
    seen={(sx,sy)}; st=[(sx,sy)]
    while st:
        x,y=st.pop()
        for a,b in((1,0),(-1,0),(0,1),(0,-1)):
            u,v=x+a,y+b
            if 0<=u<w and 0<=v<h and (u,v) not in seen and hp[u,v][3] and hp[u,v][:3]==D: seen.add((u,v)); st.append((u,v))
    return seen
best=set()
for y in range(0,h,2):
    for x in range(0,w//4,2):
        if hp[x,y][:3]==D and (x,y) not in best:
            r=flood(x,y)
            if len(r)>len(best): best=r
xs=[x for x,_ in best]; ys=[y for _,y in best]; ox0,ox1,oy0,oy1=min(xs),max(xs),min(ys),max(ys)
teo=Image.open('/home/claude/fantasy/assets/portraits/teo_dialog_70x83.png').convert('RGBA')
tpal=np.array(sorted({c[:3] for c in teo.get_flattened_data() if c[3]>200}),dtype=np.int32)
iw=ox1-ox0+1
crop=teo.crop((2,0,68,83)); s=iw/66.0*1.02*0.8   # 얼굴 80% (꽉 차지 않게, 어깨까지)
face=crop.resize((round(crop.width*s),round(crop.height*s)),Image.NEAREST) if s>=1 else shrink(crop,s,tpal,tpal[tpal.sum(1).argmin()])
lay=Image.new('RGBA',(w,h),(0,0,0,0)); lay.alpha_composite(face,(ox0+(iw-face.width)//2,oy0+3)); lp=lay.load()   # 머리 위 여백 조금, 얼굴은 액자 위쪽에
for y in range(h):
    for x in range(w):
        if (x,y) not in best: lp[x,y]=(0,0,0,0)
PIECES['face_teo']=lay.crop(lay.getbbox()); LAYOUT['face']={'x':lay.getbbox()[0],'y':lay.getbbox()[1],'mask':'팔각형 안쪽 (face_mask.png)'}
PIECES['face_mask']=Image.new('L',(w,h),0)
for _x,_y in best: PIECES['face_mask'].putpixel((_x,_y),255)
PIECES['face_mask']=PIECES['face_mask'].crop(lay.getbbox())
FRAME_BEFORE_FACE=img.copy()
img.alpha_composite(lay)
rows={}
for y in range(h):
    run=[x for x in range(w//3,w-4) if hp[x,y][3] and hp[x,y][:3]==D]
    if len(run)>80: rows[y]=(min(run),max(run))
ys=sorted(rows); groups=[];g=[ys[0]]
for y in ys[1:]:
    if y==g[-1]+1: g.append(y)
    else: groups.append(g); g=[y]
groups.append(g); groups=[g for g in groups if len(g)>=4]
# ---------- 아이콘 (수식으로 모양을 찍고 외곽선 1px) ----------
def outline(im):
    a=np.asarray(im).copy(); op=a[...,3]>0; pad=np.pad(op,1)
    ring=(~op)&(pad[:-2,1:-1]|pad[2:,1:-1]|pad[1:-1,:-2]|pad[1:-1,2:])
    a[ring]=O; return Image.fromarray(a,'RGBA')
def heart(W=21):
    """또렷한 하트: 두 원(봉우리) + 아래로 뾰족한 삼각형. 위 가운데 홈이 분명하게 (사과처럼 보이지 않게)"""
    r=W/4.0; H=int(W*0.9)
    im=Image.new('RGBA',(W,H),(0,0,0,0)); q=im.load()
    c1=(r,r); c2=(W-r,r); tip=(W/2,H-0.5)
    for y in range(H):
        for x in range(W):
            X,Y=x+0.5,y+0.5
            inside=math.hypot(X-c1[0],Y-c1[1])<=r or math.hypot(X-c2[0],Y-c2[1])<=r
            if not inside and Y>=r:   # 아래 삼각형: 양 끝(0,r)~(W,r)에서 tip까지
                half=(W/2)*(1-(Y-r)/(tip[1]-r))
                inside=abs(X-W/2)<=half
            if inside:
                col=(210,44,40,255)
                if math.hypot(X-c1[0]+r*0.3,Y-c1[1]+r*0.3)<r*0.45: col=(255,140,120,255)
                elif X>W*0.62 and Y>r*1.2 or Y>H*0.8: col=(150,24,24,255)
                q[x,y]=col
    big=Image.new('RGBA',(W+2,H+2),(0,0,0,0)); big.alpha_composite(im,(1,1)); return outline(big)
def bread(wd,ht):
    """식빵 덩어리(옆모습): 둥근 사각 몸통, 노릇한 윗면, 윗면에 크림색 칼집 3줄"""
    im=Image.new('RGBA',(wd,ht),(0,0,0,0)); d=ImageDraw.Draw(im)
    d.rounded_rectangle([0,0,wd-1,ht-1],radius=ht//2,fill=(0xc0,0x98,0x75,255))          # 몸통
    d.rounded_rectangle([0,ht//2,wd-1,ht-1],radius=ht//3,fill=(0x90,0x5f,0x4b,255))      # 아래 진한 껍질
    d.rounded_rectangle([2,1,wd-3,ht//2-1],radius=ht//3,fill=(0xd8,0xa8,0x70,255))       # 윗면 노릇
    d.line([4,2,wd-6,2],fill=(0xe8,0xcc,0x90,255))                                        # 윗면 빛
    for k in range(3):                                                                    # 칼집
        x=wd*(k+1)//4
        d.line([x-2,ht//2-1,x+1,2],fill=(0xf0,0xdc,0xa8,255)); d.line([x-1,ht//2-1,x+2,2],fill=(0x6c,0x42,0x34,255))
    big=Image.new('RGBA',(wd+2,ht+2),(0,0,0,0)); big.alpha_composite(im,(1,1)); return outline(big)
def gift(wd,ht):
    """선물상자: 뚜껑 + 몸통 + 금색 리본 십자 + 뚜껑 가운데 작은 매듭 (가로·세로 따로: 칸 정중앙에 딱 맞추려고)"""
    im=Image.new('RGBA',(wd,ht),(0,0,0,0)); d=ImageDraw.Draw(im)
    lid_y=2; lid_h=max(4,ht//4); body_y=lid_y+lid_h
    d.rectangle([1,body_y,wd-2,ht-1],fill=(200,40,36,255)); d.rectangle([wd-1-max(2,wd//5),body_y,wd-2,ht-1],fill=(140,20,20,255))
    d.rectangle([0,lid_y,wd-1,body_y-1],fill=(220,60,50,255)); d.line([0,lid_y,wd-1,lid_y],fill=(255,120,100,255))
    d.line([0,body_y-1,wd-1,body_y-1],fill=(140,20,20,255))
    rw=3 if wd%2 else 2; c=wd//2-(rw//2)
    d.rectangle([c,lid_y,c+rw-1,ht-1],fill=(0xe0,0xc0,0x70,255)); d.line([c+rw-1,lid_y,c+rw-1,ht-1],fill=(0x9a,0x6a,0x2e,255))
    d.rectangle([c-2,0,c+rw+1,lid_y+1],fill=(0xe0,0xc0,0x70,255)); d.line([c-2,lid_y+1,c+rw+1,lid_y+1],fill=(0x9a,0x6a,0x2e,255))
    big=Image.new('RGBA',(wd+2,ht+2),(0,0,0,0)); big.alpha_composite(im,(1,1)); return outline(big)
def put(ic,cx,cy,name=None):
    x,y=int(round(cx-ic.width/2)),int(round(cy-ic.height/2)); img.alpha_composite(ic,(x,y))
    if name: PIECES[name]=ic; LAYOUT[name]={'x':x,'y':y,'w':ic.width,'h':ic.height}
hp_g,hu_g=groups[0],groups[1]
x0hp,_=rows[hp_g[len(hp_g)//2]]; x0hu,_=rows[hu_g[len(hu_g)//2]]
slot_cx=XC
put(heart(21),slot_cx,(hp_g[0]+hp_g[-1]+1)/2+2,'icon_heart')   # 하트 조금 아래로 (사용자 지정)
put(bread(24,13),slot_cx,(hu_g[0]+hu_g[-1]+1)/2,'icon_bread')
def inner_run(mid,x0,x1):
    """막대 안쪽 = 그 줄에서 가장 긴 연속 어두운 구간 (테두리 외곽선·선물상자 외곽선 제외)"""
    best=(0,0);cur=None
    for x in range(x0,min(x1+2,w)):
        if hp[x,mid][:3]==D:
            cur=(cur[0],x) if cur else (x,x)
            if cur[1]-cur[0]>best[1]-best[0]: best=cur
        else: cur=None
    return best
# ---- 회색 네모(선물상자 칸)를 위아래로 옮겨 가운데 높이를 경험치 막대 가운데와 맞춤 (사용자 지정)
_xg=groups[2]; _xm=_xg[len(_xg)//2]
_r0,_r1=inner_run(_xm,bx1+3,w-1); _cx=(_r0+_r1)//2
_t=_xm
while _t>0 and not isbg(hp[_cx,_t-1]): _t-=1
_b=_xm
while _b<h-1 and not isbg(hp[_cx,_b+1]): _b+=1
XP_CY=(_t+_b+1)/2                      # 경험치 막대(테두리 포함) 세로 가운데
_dy=int(round(XP_CY-(SQ_Y0+SQ_Y1+1)/2))
if _dy:
    _sq=img.crop((SQ_X0,SQ_Y0,SQ_X1+1,SQ_Y1+1)); _sqp=_sq.load()
    for y in range(SQ_Y0,SQ_Y1+1):     # 원래 자리는 같은 줄 판 바탕으로
        ref=hp[SQ_X0-2,y]
        for x in range(SQ_X0,SQ_X1+1): hp[x,y]=ref if isbg(ref) else NAVY
    for y in range(_sq.height):         # 테두리 선만 옮겨 그림 (안쪽 판 바탕은 새 자리의 바탕 그대로)
        for x in range(_sq.width):
            if _sqp[x,y][:3] in ((32,38,62),(0x4a,0x46,0x48)) and (x in (0,_sq.width-1) or y in (0,_sq.height-1)): hp[SQ_X0+x,SQ_Y0+_dy+y]=_sqp[x,y]
    SQ_Y0+=_dy; SQ_Y1+=_dy
sx0,sx1,sy0,sy1=SQ_X0,SQ_X1,SQ_Y0,SQ_Y1   # 회색 네모 테두리
gsz=round((min(sx1-sx0,sy1-sy0)-5)*0.8*0.9)   # 선물상자 80% → 다시 10% 줄임 (사용자 지정)
# 그림(외곽선 포함) 폭·높이의 홀짝을 칸과 맞춰 중심이 정확히 겹치게
gw=gsz-1 if (gsz+2)%2!=(sx1-sx0+1)%2 else gsz
gh=gsz if (gsz+2)%2==(sy1-sy0+1)%2 else gsz+1
G=gift(gw,gh)
_gx,_gy=sx0+((sx1-sx0+1)-G.width)//2, sy0+((sy1-sy0+1)-G.height)//2
FRAME_NO_GIFT=img.copy()
img.alpha_composite(G,(_gx,_gy)); PIECES['icon_gift']=G; LAYOUT['icon_gift']={'x':_gx,'y':_gy,'w':G.width,'h':G.height}
LAYOUT['gift_slot']={'x0':sx0,'y0':sy0,'x1':sx1,'y1':sy1,'border_color_by_xp':[[0.0,'#20263e'],[0.5,'#905f4b'],[0.9,'#e0c070 + 반짝임']]}
LAYOUT['level_text_center']={'x':lv_center[0],'y':lv_center[1]}
img.save(OUT)
if LAYERS:
    import json, os
    os.makedirs(LAYERS,exist_ok=True)
    # 바탕판: 얼굴·아이콘·선물상자 없이 (하트·빵 자리, 막대 틀, 레벨 칸, 선물상자 칸 테두리만)
    base=FRAME_BEFORE_FACE.copy()
    base.save(f'{LAYERS}/status_frame.png')
    for k,v in PIECES.items(): v.save(f'{LAYERS}/{k}.png')
    bars={}
    for name,g in zip(['hp','hunger','xp'],groups[:3]):
        mid=g[len(g)//2]; x0,_=rows[mid]
        if name=='xp': x0=min(x for x in range(bx1+3,w) if hp[x,mid][:3]==D)
        r0,r1=inner_run(mid,x0,w-1)
        bars[name]={'x':r0+1,'y':g[0]+1,'w':r1-r0-1,'h':g[-1]-g[0],'fill':{'hp':'#c82824','hunger':'#de9630','xp':'#ecd678'}[name]}
    LAYOUT['bars_inner']=bars
    LAYOUT['note_ko']='원본 344x108 좌표. 화면 1.5배(516x162), 왼쪽 위 (24,24). 막대 채움은 bars_inner 안에서만. HP 숫자는 HP 막대 왼쪽에서 8px, 레벨 숫자는 level_text_center에 잉크 가운데 정렬'
    json.dump(LAYOUT,open(f'{LAYERS}/layout.json','w'),ensure_ascii=False,indent=1)
# ---- 선물상자 칸 테두리: 경험치가 찰수록 색이 변함 (Godot에서 같은 규칙으로 칠함)
SQ_STAGES=[(0.0,(32,38,62,235),'남색 (평소)'),(0.5,(0x90,0x5f,0x4b,255),'구리색 (반 넘음)'),(0.9,(0xe0,0xc0,0x70,255),'금색 + 반짝임 (90% 넘음)')]
def sq_frame(col,glow=False):
    lay=Image.new('RGBA',(w,h),(0,0,0,0)); q=lay.load()
    for x in range(SQ_X0,SQ_X1+1):
        for y in (SQ_Y0,SQ_Y1): q[x,y]=col
    for y in range(SQ_Y0,SQ_Y1+1):
        for x in (SQ_X0,SQ_X1): q[x,y]=col
    if glow:
        g=(0xe0,0xc0,0x70,110)
        for x in range(SQ_X0-1,SQ_X1+2):
            for y in (SQ_Y0-1,SQ_Y1+1): q[x,y]=g
        for y in range(SQ_Y0-1,SQ_Y1+2):
            for x in (SQ_X0-1,SQ_X1+1): q[x,y]=g
    return lay

# ---------- 미리보기: 원본 해상도를 화면 1.5배 ----------
W2,H2=round(w*SCALE),round(h*SCALE)
big=img.resize((W2,H2),Image.NEAREST); d=ImageDraw.Draw(big)
fs=glob.glob('/usr/share/fonts/**/*CJK*Bold*.tt*',recursive=True) or glob.glob('/usr/share/fonts/**/*CJK*.tt*',recursive=True)
for g,col,fr in zip(groups[:3],[(200,40,36),(222,150,48),(236,214,120)],[0.72,0.55,0.4]):
    mid=g[len(g)//2]; x0,x1=rows[mid]
    if col==(236,214,120): x0=min(x for x in range(bx1+3,w) if hp[x,mid][:3]==D)
    r0,r1=inner_run(mid,x0,w-1); x0=r0+1; x1=r1-1   # 막대 안쪽 처음부터 끝까지
    ww=max(1,int((x1-x0)*fr))
    d.rectangle([x0*SCALE,(g[0]+1)*SCALE,(x0+ww)*SCALE,(g[-1])*SCALE],fill=col); d.rectangle([x0*SCALE,(g[0]+1)*SCALE,(x0+ww)*SCALE,(g[0]+1)*SCALE+2],fill=tuple(min(255,c+70) for c in col))
g=groups[0]; x0,_=rows[g[len(g)//2]]
d.text(((x0+8)*SCALE,(g[0]+g[-1]+1)/2*SCALE),'72 / 100',fill=(255,240,230),font=ImageFont.truetype(fs[0],20),anchor='lm')
fl=ImageFont.truetype(fs[0],26); t='3'
bb=d.textbbox((0,0),t,font=fl)   # 글자 실제 잉크 범위로 맞춤 (글꼴 여백 무시)
d.text((lv_center[0]*SCALE-(bb[0]+bb[2])/2,lv_center[1]*SCALE-(bb[1]+bb[3])/2),t,fill=(255,236,170),font=fl)   # 잉크 가운데 = 안쪽 면 가운데 (Godot: 글자 잉크 기준 가운데 정렬, 필요하면 세로 1~2px 보정)
bg=Image.open('/home/claude/fantasy/assets/ui/dialog/preview_1920.png').convert('RGBA')
bg.alpha_composite(big,(24,24)); bg.convert('RGB').save(PREV)
print(img.size,(W2,H2))
# ---- 경험치 단계별 미리보기 (30% / 70% / 95%)
import os
_frames=[]
for xp,(th,col,label) in zip([0.3,0.7,0.95],SQ_STAGES):
    base=img.copy(); base.alpha_composite(sq_frame(col,glow=(th>=0.9)))
    B=base.resize((W2,H2),Image.NEAREST); dd=ImageDraw.Draw(B)
    for g,c,fr in zip(groups[:3],[(200,40,36),(222,150,48),(236,214,120)],[0.72,0.55,xp]):
        mid=g[len(g)//2]; x0,x1=rows[mid]
        if c==(236,214,120): x0=min(x for x in range(bx1+3,w) if hp[x,mid][:3]==D)
        r0,r1=inner_run(mid,x0,w-1); a0=r0+1; a1=r1-1
        ww=max(1,int((a1-a0)*fr))
        dd.rectangle([a0*SCALE,(g[0]+1)*SCALE,(a0+ww)*SCALE,(g[-1])*SCALE],fill=c); dd.rectangle([a0*SCALE,(g[0]+1)*SCALE,(a0+ww)*SCALE,(g[0]+1)*SCALE+2],fill=tuple(min(255,v+70) for v in c))
    dd.text((lv_center[0]*SCALE-(bb[0]+bb[2])/2,lv_center[1]*SCALE-(bb[1]+bb[3])/2),'3',fill=(255,236,170),font=fl)
    T=Image.new('RGBA',(W2,H2+30),(40,44,40,255)); T.alpha_composite(B,(0,30))
    ImageDraw.Draw(T).text((8,4),f'경험치 {int(xp*100)}% — {label}',fill=(255,255,255),font=ImageFont.truetype(fs[0],18))
    _frames.append(T)
S3=Image.new('RGBA',(W2,(H2+30)*3),(0,0,0,255))
for i,f in enumerate(_frames): S3.alpha_composite(f,(0,i*(H2+30)))
S3.convert('RGB').save(os.path.join(os.path.dirname(PREV),'hud_xp_gift_stages.png'))
