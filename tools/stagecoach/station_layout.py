"""역참 여관 배치 시안 (2배 배경 + 캐릭터 1배). 낮: 울타리 안 말 + 앞에 마차(말·마부 연결) / 밤: 마차만, 말 없음. 2026-12-04"""
import sys; sys.path.insert(0,'/home/claude/pack_tools')
import coach_compose as cc
from PIL import Image, ImageEnhance
import random
V='/home/claude/fantasy/assets/backgrounds/v0.8/sprites/'
ST='/home/claude/fantasy/assets/backgrounds/station/'
def t(p,s=2): im=Image.open(V+p).convert('RGBA'); return im.resize((im.width*s,im.height*s),Image.NEAREST)
W,H=800,512
ROAD_Y=320   # 큰길 3칸 (2배 = 192px): 위 경계 / 흙 / 아래 경계
def ground(night=False):
    """v0.8 규칙대로 자연스럽게 (모두 2배):
    풀 27(001~004 70% / 005~008 30%, 009~012 큰 얼룩), 길 경계 29+19(작은 돌·돌출 풀) 섞기,
    흙 28(자갈 많은 001·002·006 위주, 가운데 줄 희미한 바퀴자국), 자갈무리 30, 바위 62+그림자 65, 장식 70."""
    N=night
    G,D,E,B,DEC=('33_01','33_02','33_03','19','70_01') if N else ('27','28','29','19','70')
    bg=Image.new('RGBA',(W,H)); r=random.Random(11)
    g1=[t(f'{G}/{i:03d}.png') for i in (1,2,3,4)]; g2=[t(f'{G}/{i:03d}.png') for i in (5,6,7,8)]
    for y in range(0,H,64):
        for x in range(0,W,64): bg.alpha_composite(r.choice(g1) if r.random()<0.7 else r.choice(g2),(x,y))
    big=[t(f'{G}/{i:03d}.png') for i in (9,10,11,12)]
    for (bx,by) in ((576,0),(704,192)):
        for k,(dx,dy) in enumerate(((0,0),(64,0),(0,64),(64,64))): bg.alpha_composite(big[k],(bx+dx,by+dy))
    nb=(lambda im: night_obj(im)) if N else (lambda im: im)   # 19·30은 밤판이 없어 물체처럼 어둡게
    top=[t(f'{E}/{i:03d}.png') for i in (2,14,15)]+([] if N else [t(f'{B}/{i:03d}.png') for i in (2,3)])   # 19는 밤판이 없어 밤엔 뺌
    bot=[t(f'{E}/{i:03d}.png') for i in (8,16,17)]+([] if N else [t(f'{B}/{i:03d}.png') for i in (5,6)])
    gravel=[t(f'{D}/{i:03d}.png') for i in (1,2,6)]; plain=[t(f'{D}/{i:03d}.png') for i in (3,4,5)]
    rut=t(f'{D}/007.png'); worn=t(f'{D}/012.png')
    for x in range(0,W,64):
        bg.alpha_composite(r.choice(top),(x,ROAD_Y))
        m=rut if r.random()<0.55 else (r.choice(gravel) if r.random()<0.7 else r.choice(plain))   # 밟힌 밝은 흙(012)은 밤에 한곳만 밝게 몰려 뺌
        bg.alpha_composite(m,(x,ROAD_Y+64))
        bg.alpha_composite(r.choice(bot),(x,ROAD_Y+128))
    # 여관 문 앞에서 길까지 밟힌 흙
    bare=[t(f'{DEC}/{i:03d}.png') for i in (21,22,23,24)]
    bg.alpha_composite(bare[3],(150,ROAD_Y-20)); bg.alpha_composite(bare[1],(120,ROAD_Y-6))
    # 자갈 무리 (길 위에 고르지 않게)
    pebbles=[nb(t(f'30/{i:03d}.png')) for i in (15,16,17)]
    for _ in range(14):
        bg.alpha_composite(r.choice(pebbles),(r.randrange(0,W-32),r.randrange(ROAD_Y+30,ROAD_Y+170)))
    # 장식: 풀밭엔 무리지어 (균등 반복 피함), 길 경계엔 긴 풀로 직선 가리기
    grass=[t(f'{DEC}/{i:03d}.png') for i in range(1,9)]; flow=[t(f'{DEC}/{i:03d}.png') for i in range(9,21)]
    for (cx,cy) in ((560,40),(720,120),(60,10),(330,30),(760,300),(470,10)):
        for _ in range(r.randint(2,4)):
            bg.alpha_composite(r.choice(flow if r.random()<0.55 else grass),(cx+r.randrange(-40,40),cy+r.randrange(-15,25)))
    x=0
    while x<W:
        bg.alpha_composite(r.choice(grass),(x,ROAD_Y-10+r.randrange(0,10))); x+=r.choice((48,70,96,130))
    x=0
    while x<W:
        bg.alpha_composite(r.choice(grass),(x,ROAD_Y+150+r.randrange(0,12))); x+=r.choice((48,70,96,130))
    return bg
ROCKS=[(t('62/001.png'),t('65/62_001_shadow.png')),(t('62/002.png'),t('65/62_002_shadow.png'))]
def rocks(S,night=False):
    for (rk,sh),(x,y) in zip(ROCKS[1:]+ROCKS[:1],((40,ROAD_Y+170),(690,ROAD_Y+168))):   # 표지판 옆 큰 바위 뺌
        S.alpha_composite(sh,(x+6,y+8)); S.alpha_composite(night_obj(rk) if night else rk,(x,y))
FH,FV,FW,FE=t('05/001.png'),t('05/002.png'),t('05/007.png'),t('05/008.png')
HAY,CART,BARREL=t('04/012.png'),t('04/005.png'),t('04/002.png')
inn=Image.open(ST+'station_inn.png').convert('RGBA'); inn=inn.resize((inn.width*2,inn.height*2),Image.NEAREST)
sign=Image.open(ST+'station_signpost.png').convert('RGBA').resize((64,64),Image.NEAREST)
PX=16+2*158; PC=5   # 울타리를 여관 오른쪽 벽에 붙임
BACK=112; FRONT=272
COACH_Y=230   # 마차를 길 위쪽 가장자리(울타리 쪽)로
COACH_X=257   # 마차를 뒤(왼쪽)로 40px
def back_layer(S):
    for c in range(PC): S.alpha_composite(FH,(PX+c*64,BACK))
    S.alpha_composite(inn,(16,336-inn.height))   # 여관을 울타리 위에 (간판이 울타리를 가림)
def paddock_ground(S):
    D=t('70/023.png'); S.alpha_composite(D,(PX+60,BACK+120)); S.alpha_composite(t('70/021.png'),(PX+190,BACK+150))
def front_layer(S):
    for c in range(PC): S.alpha_composite(FH,(PX+c*64,FRONT))
    hx,hy=STATIONS[STATION[0]]['hay']; S.alpha_composite(HAY,(hx,hy)); S.alpha_composite(HAY,(hx+4,hy+42))   # 짚더미: 울타리 오른쪽 끝 안쪽
    pass   # 말머리 말뚝 표지판 뺌 (여관 간판만 남김)
H_='/home/claude/horse_anim/'
def hz(n,flip=False):
    im=Image.open(H_+n).convert('RGBA'); return im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im
# 말 털색 바꾸기 (몸통 4색 + 갈기). 마구·흰 발·외곽선은 그대로
SRC={'main':(0x90,0x5f,0x4b),'mid':(0x6c,0x42,0x34),'dark':(0x56,0x3a,0x33),'light':(0xc0,0x98,0x75),'mane':(0x37,0x22,0x1f)}
COATS={
 '밤색':None,
 '흑마':{'main':(62,52,54),'mid':(48,40,42),'dark':(36,30,32),'light':(96,86,86),'mane':(22,18,20)},
 '회색':{'main':(156,152,146),'mid':(126,122,118),'dark':(98,95,93),'light':(206,202,196),'mane':(78,76,78)},
 '적갈':{'main':(172,92,52),'mid':(142,72,42),'dark':(112,56,36),'light':(212,142,92),'mane':(150,76,42)},
 '황갈':{'main':(198,162,102),'mid':(166,132,82),'dark':(132,102,64),'light':(228,204,152),'mane':(42,32,30)},
}
def coat(im,name):
    m=COATS[name]
    if not m: return im
    im=im.copy(); a=im.load(); rev={v:k for k,v in SRC.items()}
    for y in range(im.height):
        for x in range(im.width):
            p=a[x,y]
            if p[3] and p[:3] in rev: a[x,y]=(*m[rev[p[:3]]],255)
    return im
_cache={}
def horse(n,flip=False,col='밤색'):
    k=(n,flip,col)
    if k not in _cache: _cache[k]=coat(hz(n,flip),col)
    return _cache[k]
# 역참마다 말 털색과 자리만 바꿔 구별한다 (2026-12-04). 말: (그림, 좌우반전, 털색, x, y) / coach = 마차 끄는 말 털색 / hay = 짚더미 위치
STATIONS={
 '오크링':   {'horses':[('rest_se',False,'회색',30,-22),('rest_e2',True,'흑마',150,18)],'coach':'밤색','hay':(628,150)},
 '버들목':   {'horses':[('rest_e2',False,'적갈',20,10),('rest_ne',True,'황갈',170,-20)],'coach':'밤색','hay':(628,150)},
 '강가 나루':{'horses':[('rest_n',False,'황갈',60,-20),('rest_se',True,'밤색',150,16)],'coach':'회색','hay':(620,156)},
 '리벤':     {'horses':[('rest_e2',True,'흑마',40,14),('rest_se',False,'적갈',160,-24)],'coach':'밤색','hay':(628,150)},
 '회색 성채':{'horses':[('rest_s',False,'흑마',40,-18),('rest_e2',True,'회색',150,16)],'coach':'흑마','hay':(624,152)},
 '피난민 마을':{'horses':[('rest_ne',False,'밤색',70,-16)],'coach':'적갈','hay':(628,150)},   # 피난민 마을은 말이 한 마리뿐
 '하슬':     {'horses':[('rest_se',True,'황갈',30,-20),('rest_e2',False,'밤색',160,18)],'coach':'회색','hay':(628,150)},
}
STATION=['오크링']
def paddock_horses(S,k=0):
    for j,(n,flip,col,x,y) in enumerate(STATIONS[STATION[0]]['horses']):
        S.alpha_composite(horse(f'{n}_{(k+j*4)%9:02d}.png',flip,col),(PX+x,BACK+y))
def night_obj(im):
    """밤 팔레트판이 없는 물체(여관·울타리·건초·마차)만 어둡게. 바닥은 밤 타일을 쓴다"""
    a=im.split()[3]; rgb=ImageEnhance.Brightness(im.convert('RGB')).enhance(0.42)
    o=Image.blend(rgb,Image.new('RGB',im.size,(36,46,92)),0.32).convert('RGBA'); o.putalpha(a); return o
if __name__=='__main__':
    R='/home/claude/fantasy/assets/vehicles/stagecoach/coach_v4_200/roll_east_fixed/'
    coach=Image.open(R+'roll_e_00.png'); P='/home/claude/fantasy/assets/characters_pixellab/coachman/sit_x125/'
    drv=[Image.open(P+f'sit_east_{i}.png') for i in (0,1)]
    G=ground(); frames=[]
    paddock_ground(G); rocks(G)
    for k in range(18):
        D=G.copy(); back_layer(D); paddock_horses(D,k); front_layer(D)
        D.alpha_composite(cc.compose(coach,hz(f'rest_e2_{(k+2)%9:02d}.png'),drv[(k//4)%2]),(COACH_X,COACH_Y)); frames.append(D)
    frames[0].save('/home/claude/c01_review/station_day_mock.png')
    # 역참 7곳 비교
    from PIL import ImageDraw, ImageFont
    fnt=ImageFont.truetype('/usr/share/fonts/opentype/noto/NotoSansCJK-DemiLight.ttc',20)
    sheet=Image.new('RGBA',(W*2+8,(H*3//4+30)*4),(30,30,30,255)); dr=ImageDraw.Draw(sheet)
    for i,name in enumerate(STATIONS):
        STATION[0]=name; D=G.copy(); back_layer(D); paddock_horses(D,0); front_layer(D)
        D.alpha_composite(cc.compose(coach,coat(hz('rest_e2_00.png'),STATIONS[name]['coach']),drv[0]),(COACH_X,COACH_Y))
        x0=(i%2)*(W+8); y0=(i//2)*(H*3//4+30)
        dr.text((x0+6,y0+2),name,fill=(255,230,120),font=fnt)
        sheet.alpha_composite(D.crop((0,40,W,40+H*3//4)),(x0,y0+28))
    sheet.save('/home/claude/c01_review/station_variants.png'); STATION[0]='오크링'
    P_=[f.convert('RGB').quantize(colors=220,method=Image.MEDIANCUT) for f in frames]
    P_[0].save('/home/claude/c01_review/station_day.gif',save_all=True,append_images=P_[1:],duration=200,loop=0,optimize=True)
    N=ground(night=True); rocks(N,True); L=Image.new('RGBA',(W,H)); back_layer(L); front_layer(L); L.alpha_composite(coach,(COACH_X,COACH_Y))
    N.alpha_composite(night_obj(L)); N.save('/home/claude/c01_review/station_night_mock.png')
