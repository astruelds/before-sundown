# 망자 하몬: 걸어 나가 잡고 물기 + 지팡이 줍기, 8방향
#  frames/ (build_harmon.py 결과)를 읽어
#  - frames/bite/<dir>/00..03.png  : 잡기 4번째 프레임에서 머리만 내밀어 무는 그림 (+입 앞 충격 별)
#  - fx/staff_ground_<dir>.png      : 바닥에 누운 지팡이
#  - harmon_attack_seq.json          : 프레임 순서·시간·이동 (Godot이 그대로 재생)
#  - preview/bite_<dir>.gif, pickup_<dir>.gif
import os, sys, json, math, random
from PIL import Image, ImageDraw
BASE=sys.argv[1]           # .../harmon_undead
F=f'{BASE}/frames'; OUTP=f'{BASE}/preview'; FX=f'{BASE}/fx'
os.makedirs(OUTP,exist_ok=True); os.makedirs(FX,exist_ok=True)
DIRS={'east':(1,0),'south-east':(1,1),'south':(0,1),'south-west':(-1,1),'west':(-1,0),'north-west':(-1,-1),'north':(0,-1),'north-east':(1,-1)}
GREY={(200,198,194),(154,150,147),(110,106,106),(74,70,72),(46,42,43),(236,40,32),(255,150,120),(238,238,234)}
OUT=(27,14,14,255); W1=(144,95,75,255); D=(86,58,51,255); M=(108,66,52,255); ROBE=(55,34,31,255)
ld=lambda a,d,i: Image.open(f'{F}/{a}/{d}/{i:02d}.png').convert('RGBA')
n_of=lambda a,d: len([x for x in os.listdir(f'{F}/{a}/{d}') if x.endswith('.png')])

def burst(cx,cy,r,seed,n=6):
    L=Image.new('RGBA',(100,100),(0,0,0,0)); dr=ImageDraw.Draw(L); rnd=random.Random(seed)
    def poly(R,ri):
        pts=[]
        for i in range(n*2):
            a=-math.pi/2+i*math.pi/n+rnd.uniform(-.15,.15)
            rr=R*(1 if i%2==0 else ri)*(rnd.uniform(.8,1.0) if i%2==0 else 1)
            pts.append((cx+rr*math.cos(a),cy+rr*math.sin(a)))
        return pts
    dr.polygon(poly(r+1,0.5),fill=OUT); dr.polygon(poly(r,0.5),fill=(242,196,46,255)); dr.polygon(poly(r*0.6,0.55),fill=(255,248,220,255))
    return L

def bite_frames(d):
    base=ld('grab',d,5); bp=base.load(); bb=base.getbbox(); H=bb[3]-bb[1]
    neck=bb[1]+int(H*0.55)
    def head(x,y):
        if y>neck or not bp[x,y][3]: return False
        c=bp[x,y][:3]
        if c in GREY: return True
        if c==OUT[:3]: return any(0<=x+a<100 and 0<=y+b<100 and bp[x+a,y+b][3] and bp[x+a,y+b][:3] in GREY for a,b in((1,0),(-1,0),(0,1),(0,-1)))
        return False
    Hs=[(x,y) for y in range(100) for x in range(100) if head(x,y)]
    vx,vy=DIRS[d]
    s1=(vx, 1)   # 앞으로 + 아래로 숙이며 물기. 뒷모습도 아래로 숙임 (위로 올리면 목이 떨어져 보임)
    def shifted(k):
        f=base.copy(); p=f.load(); dx,dy=s1[0]*k,s1[1]*k
        for x,y in Hs: p[x,y]=(0,0,0,0) if y<neck-6 else ROBE
        for x,y in Hs:
            if 0<=x+dx<100 and 0<=y+dy<100: p[x+dx,y+dy]=bp[x,y]
        return f
    # 입 위치: 머리 덩어리에서 진행 방향 쪽 끝, 머리 아래쪽 60% 높이
    hy0=min(y for _,y in Hs); hy1=max(y for _,y in Hs); my=hy0+int((hy1-hy0)*(0.62 if vy>=0 else 0.35))
    cand=[(x,y) for x,y in Hs if abs(y-my)<=3] or Hs
    fx_=max(cand,key=lambda p:p[0]*vx+p[1]*vy*0.6)
    mx=fx_[0]+vx*3; my2=fx_[1]+(2 if vy>0 else (-3 if vy<0 else 0))
    if vx==0: mx=sum(x for x,_ in cand)//len(cand)
    F0=base; F1=shifted(1); F2=shifted(2); F3=shifted(1)
    if d not in NO_STAR:
        F2.alpha_composite(burst(mx+s1[0]*2,my2+s1[1]*2,5.5,3)); F3.alpha_composite(burst(mx+s1[0],my2+s1[1],3.2,5))
    od=f'{F}/bite/{d}'; os.makedirs(od,exist_ok=True)
    for i,f in enumerate([F0,F1,F2,F3]): f.save(f'{od}/{i:02d}.png')
    return [F0,F1,F2,F3]

def ground_staff_img(d):
    """바닥 지팡이 30px: 가는 끝 + 손잡이 쪽 두꺼움. 방향에 따라 가로/세로/대각"""
    h=Image.new('RGBA',(34,6),(0,0,0,0)); px=h.load(); y=4; N=30; TH=13
    for i in range(N):
        x=2+i; px[x,y]=OUT; px[x,y-1]=W1 if i%9 else D
        if i<TH: px[x,y-2]=OUT
        else: px[x,y-2]=D if i<N-3 else M; px[x,y-3]=OUT
    px[1,y-1]=OUT; px[32,y-1]=OUT; px[32,y-2]=OUT
    vx,vy=DIRS[d]
    if vy==0: return h if vx>0 else h.transpose(Image.FLIP_LEFT_RIGHT)
    if vx==0: return h.rotate(90,expand=True)                    # 세로 (위·아래 보는 방향)
    r=h.rotate(-35 if vx*vy>0 else 35,expand=True,resample=Image.NEAREST)
    return r.crop(r.getbbox())

def feet(img):
    bb=img.getbbox(); return ((bb[0]+bb[2])//2, bb[3]-1)

def place(canvas,spr,cx,cy):
    canvas.alpha_composite(spr,(int(cx-spr.width/2),int(cy-spr.height+1)))

STEP=4; DROP=32
NO_STAR={'north','north-east','north-west'}   # 북쪽(등 돌린 쪽)으로 공격하면 맞는 곳이 몸에 가려 보이지 않으므로 타격 표시 없음 (사용자 지정)
NO_DROP={'north-east','north-west'}   # 사용자 지정: 북동(과 좌우반전 북서)은 지팡이를 던지지 않고 손에 든 채 잡음
seq_json={}
for d,(vx,vy) in DIRS.items():
    n=math.hypot(vx,vy); ux,uy=vx/n,vy/n
    B=bite_frames(d)
    gs=ground_staff_img(d); gs.save(f'{FX}/staff_ground_{d}.png')
    fx0,fy0=feet(ld('idle_red',d,0))
    # ---- 물기 공격 순서 (move = 이 프레임에서 앞으로 가는 px)
    seq=[('walk_red',0,250,0)]+[('walk_red',i,100,STEP) for i in range(1,5)]
    seq+=[('grab',2,110,0),('grab',3,110,1),('grab',4,450,1),('grab',5,90,4)]
    for r in range(2): seq+=[('bite',1,70,0),('bite',2,110,0),('bite',3,70,0),('bite',0,150,0)]
    seq+=[('grab',7,350,2),('grab',8,400,0)]
    staff_from=5   # seq 번호: 팔을 드는 'grab 3'부터 지팡이가 뒤쪽 바닥에 나타남
    seq_json[d]={'bite_attack':[{'anim':a,'frame':i,'ms':ms,'move_px':mv} for a,i,ms,mv in seq],
                 'staff_drop':None if d in NO_DROP else {'from_step':6,'behind_px':DROP,'sprite':f'fx/staff_ground_{d}.png'},
                 'needs_pickup':d not in NO_DROP}
    # 미리보기
    PAD=50; W=100+2*PAD; fr=[]; du=[]; x=y=0.0; staff_at=None
    for k,(a,i,ms,mv) in enumerate(seq):
        x+=ux*mv; y+=uy*mv
        img=B[i] if a=='bite' else ld(a,d,i)
        b=Image.new('RGBA',(W,W),(60,72,52,255))
        if a=='grab' and i==3 and staff_at is None and d not in NO_DROP:
            staff_at=(PAD+x+fx0-ux*DROP, PAD+y+fy0-uy*DROP)
        if staff_at: place(b,gs,*staff_at)
        b.alpha_composite(img,(int(PAD+x),int(PAD+y)))
        fr.append(b.resize((W*3,W*3),Image.NEAREST).convert('RGB')); du.append(ms)
    fr[0].save(f'{OUTP}/bite_{d}.gif',save_all=True,append_images=fr[1:],duration=du,loop=0)
    # ---- 줍기: 바닥 지팡이 앞에 두고 숙여 쥠 → 지팡이 든 대기
    pk=[('pickup_nostaff',0,250),('pickup_nostaff',1,120),('pickup_nostaff',2,300),('pickup_nostaff',3,150)]+[('idle_red',i,200) for i in range(4)]
    seq_json[d]['pickup']={'frames':[{'anim':a,'frame':i,'ms':ms} for a,i,ms in pk],
                           'staff_ground_until_step':3,'staff_front_px':16}
    fx1,fy1=feet(ld('pickup_nostaff',d,0)); W=100; fr=[]; du=[]
    for k,(a,i,ms) in enumerate(pk):
        b=Image.new('RGBA',(W,W),(60,72,52,255))
        if k<3: place(b,gs,fx1+ux*16,fy1+uy*16+ (0 if vy>=0 else 0))
        img=ld(a,d,i)
        if k<3 and vy<0:   # 북쪽: 지팡이가 몸 뒤(위)라 몸을 위에 그림
            b.alpha_composite(img)
        else: b.alpha_composite(img)
        fr.append(b.resize((W*4,W*4),Image.NEAREST).convert('RGB')); du.append(ms)
    fr[0].save(f'{OUTP}/pickup_{d}.gif',save_all=True,append_images=fr[1:],duration=du,loop=0)
json.dump(seq_json,open(f'{BASE}/harmon_attack_seq.json','w'),ensure_ascii=False,indent=1)
print('ok')

# ===================== 나머지 동작: 내려치기 · 휘두르기 · 종 치기 · 웅크리기 · 쓰러짐 · 대기 · 걷기 =====================
# 원칙 (2026-12-06 사용자 결정): PixelLab 동작을 그대로 쓰고 효과는 작게. 날아가는 초승달·충격파 없음.
# 모든 공격은 공격 전 멈춤(예고) 0.45초.
SEQ={
 'staff_slam':  [(0,110),(1,90),(2,90),(3,90),(4,90),(5,90),(6,450),(7,60,'star'),(7,60),(8,350)],    # 6=지팡이 높이 든 채 멈춤, 7=내려침(판정)
 'staff_sweep': [(0,110),(1,90),(2,90),(3,90),(4,450),(5,60),(6,60,'star'),(6,60),(7,90),(8,350)],    # 4=뒤로 당긴 채 멈춤, 5~7=휘두름(판정)
 'bell_ring':   [(0,120),(1,100),(2,100),(3,400),(4,90),(5,90),(6,90),(7,90),(4,90),(5,90),(6,90),(7,90),(8,200)],  # 3=종 든 채 멈춤
 'crouch_red':  [(0,90),(1,90),(2,120),(3,200),(4,250)],
 'death':       [(0,120),(1,120),(2,100),(3,100),(4,100),(5,150),(6,1000)],
 'idle_red':    [(i,200) for i in range(8)],
 'walk_red':    [(i,110) for i in range(8)],
 'idle':        [(i,220) for i in range(8)],
 'walk':        [(i,140) for i in range(8)],
}
HIT={'staff_slam':[7],'staff_sweep':[5,6,7]}
STAR={'staff_slam':(7,None),'staff_sweep':(6,None)}   # 맞는 순간 2프레임 (같은 그림): 첫 번째만 지팡이 끝 반짝임, 두 번째는 없음 (사용자 지정)
WOOD={(144,95,75),(108,66,52),(86,58,51)}
def staff_tip(img,d,side=False):
    vx,vy=DIRS[d]; p=img.load(); fx0,fy0=feet(img); best=None
    for y in range(100):
        for x in range(100):
            if p[x,y][3] and p[x,y][:3] in (WOOD if not side else {(144,95,75),(108,66,52)}):   # 휘두르기는 밝은 나뭇결만 (어두운 색은 옷과 같음)
                s=math.hypot(x-fx0,y-(fy0-25)) + 0.5*((x-fx0)*vx+(y-fy0)*vy)   # 몸 가운데서 가장 먼 지팡이 끝 (+보는 방향 가중)
                if d=='north': s=abs(x-fx0)   # 북쪽(뒷모습)은 지팡이가 옆으로 뻗음
                if side:   # 휘두르기: 옆모습·앞대각은 보는 쪽으로 가장 멀리 나간 끝, 정면·뒷모습은 몸에서 가장 먼 끝
                    s=(x-fx0)*vx - abs(y-(fy0-28))*0.3 if (vx and vy>=0) else math.hypot(x-fx0,y-(fy0-28))
                if best is None or s>best[0]: best=(s,x,y)
    if not best: return None
    tx,ty=best[1],best[2]
    # 타격 표시는 지팡이 끝 바로 앞 (겹치지 않게): 끝 근처 지팡이 픽셀의 중심 → 끝 방향으로 별 반지름만큼 밀어냄
    pts=[(x,y) for y in range(max(0,ty-10),min(100,ty+11)) for x in range(max(0,tx-10),min(100,tx+11))
         if p[x,y][3] and p[x,y][:3] in (WOOD if not side else {(144,95,75),(108,66,52)}) and math.hypot(x-tx,y-ty)<=10]
    cx=sum(x for x,_ in pts)/len(pts); cy=sum(y for _,y in pts)/len(pts)
    ux,uy=tx-cx,ty-cy; n=math.hypot(ux,uy) or 1
    if n<1.5: ux,uy=tx-fx0,ty-(fy0-25); n=math.hypot(ux,uy) or 1
    return (round(tx+ux/n*7), round(ty+uy/n*7))
for d in DIRS:
    for a,sq in SEQ.items():
        if not os.path.isdir(f'{F}/{a}/{d}'): continue
        ent=[{'frame':e[0],'ms':e[1],**({'star':True} if len(e)>2 and d not in NO_STAR else {})} for e in sq]
        if a in STAR:
            big,small=STAR[a]; tip=staff_tip(ld(a,d,big),d,side=(a=='staff_sweep'))
            if tip and d not in NO_STAR:
                seq_json[d].setdefault('fx',{})[a.replace('staff_','')+'_hit_star']={'frame':big,'small_frame':small,'x':tip[0],'y':tip[1]}
        seq_json[d][a]={'frames':ent,'hit_frames':HIT.get(a,[])}
        # 미리보기
        fr=[];du=[]
        for k,e in enumerate(sq):
            i,ms=e[0],e[1]
            b=Image.new('RGBA',(100,100),(60,72,52,255)); b.alpha_composite(ld(a,d,i))
            t=seq_json[d].get('fx',{}).get(a.replace('staff_','')+'_hit_star') if a in STAR else None
            if t and len(e)>2 and d not in NO_STAR: b.alpha_composite(burst(t['x'],t['y'],5.5,3))   # 물기와 같은 타격 표시 (사용자 지정)
            if False:
                t2=staff_tip(ld(a,d,i),d,side=True) if a=='staff_sweep' else (t['x'],t['y'])   # 휘두르기는 지팡이가 계속 움직이니 그 프레임의 끝에
                b.alpha_composite(burst(t2[0],t2[1],2.5,9))
            fr.append(b.resize((300,300),Image.NEAREST).convert('RGB')); du.append(ms)
        fr[0].save(f'{OUTP}/{a}_{d}.gif',save_all=True,append_images=fr[1:],duration=du,loop=0)
# 내려치기 별 그림 (Godot에서 지팡이 끝 위치에 띄움)
h=burst(50,50,5.5,3); h.crop(h.getbbox()).save(f'{FX}/hit_star.png')   # 모든 타격(물기·내려치기·휘두르기) 공통 표시
json.dump(seq_json,open(f'{BASE}/harmon_attack_seq.json','w'),ensure_ascii=False,indent=1)
print('all ok')
