# 이장 하몬 / 망자 하몬 PixelLab zip → 게임용 8방향 프레임 정리
#  - 캔버스 통일(가운데 기준): 망자 100x100, 이장 84x84
#  - 서쪽 계열(west, north-west, south-west)은 동쪽 계열 좌우 반전
#  - 공격 모드 동작은 빨간 눈 (흰 눈동자 eeeeea → 빨강, 옆모습은 눈구멍 고리 찾아 칠함)
#  - 줍기: 바닥 물건(몸과 떨어진 작은 덩어리) 삭제
import sys, os, glob, json, shutil
from PIL import Image, ImageOps
R=(236,40,32,255); L=(255,150,120,255)
EYE_W=(238,238,234); HI=(200,198,194)
DIRS=['east','north-east','north','south','south-east']
MIRROR={'west':'east','north-west':'north-east','south-west':'south-east'}

def redeyes(f,dn='east',yellow=False):
    if dn.startswith('north'): return f   # 뒷모습: 눈이 안 보임
    p=f.load(); w,h=f.size; hit=0
    bb=f.getbbox(); H=bb[3]-bb[1]; ymin=int(bb[1]+H*0.12); ymax=int(bb[1]+H*0.45)   # 얼굴 띠 (머리카락 끝·발 제외)
    for y in range(ymin,ymax):
        for x in range(w):
            c=p[x,y]
            if c[3] and c[:3]==(192,152,117) and any(p[x+dx,y+dy][3] and p[x+dx,y+dy][:3] in ((144,95,75),(108,66,52)) for dx,dy in((1,0),(-1,0),(0,1),(0,-1))): continue   # 지팡이 결(밝은 나무)은 눈 아님
            if c[3] and (c[:3] in (EYE_W,(192,152,117)) or (yellow and c[:3]==(224,192,112))) and any(p[x+dx,y+dy][3] and p[x+dx,y+dy][:3] in (((46,42,43),(74,70,72),(27,14,14),(154,106,46)) if yellow else ((46,42,43),(74,70,72),(27,14,14))) for dx,dy in((1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,-1),(1,-1),(-1,1))):
                p[x,y]=R; hit+=1   # 눈구멍(어두운 색) 옆의 흰 점만 = 눈. 머리카락 하이라이트 제외
    # 흰 눈동자 옆 밝은 회색 1px는 빛 번짐으로
    for y in range(1,h-1):
        for x in range(1,w-1):
            if p[x,y][3] and p[x,y][:3]==HI and any(p[x+dx,y+dy][:4]==R for dx,dy in((1,0),(-1,0),(0,1),(0,-1))): p[x,y]=L
    if hit==0:   # 옆모습: 눈구멍 고리(2e2a2b 양끝, 4a4648 위) 안쪽 3칸
        g=lambda a,b:p[a,b][:3] if p[a,b][3] else None
        for y in range(max(1,ymin),ymax):
            for x in range(1,w-3):
                if g(x-1,y)==(46,42,43) and g(x+2,y)==(46,42,43) and g(x,y-1)==(74,70,72) and g(x+1,y-1)==(74,70,72):
                    p[x,y]=L; p[x+1,y]=R; p[x,y+1]=R
    return f

def drop_loose(f, keep_min=60):
    """몸과 떨어진 작은 덩어리(바닥 물건) 삭제"""
    w,h=f.size; p=f.load(); seen=[[0]*w for _ in range(h)]; comps=[]
    for y in range(h):
        for x in range(w):
            if p[x,y][3] and not seen[y][x]:
                st=[(x,y)]; seen[y][x]=1; c=[]
                while st:
                    a,b=st.pop(); c.append((a,b))
                    for dx in(-1,0,1):
                        for dy in(-1,0,1):
                            u,v=a+dx,b+dy
                            if 0<=u<w and 0<=v<h and not seen[v][u] and p[u,v][3]: seen[v][u]=1; st.append((u,v))
                comps.append(c)
    big=max(comps,key=len)
    for c in comps:
        if c is not big and len(c)<keep_min:
            for a,b in c: p[a,b]=(0,0,0,0)
    return f

def norm(f,S):
    b=Image.new('RGBA',(S,S),(0,0,0,0)); b.alpha_composite(f,((S-f.width)//2,(S-f.height)//2)); return b

ANIM_U={  # PixelLab 폴더 → (게임 이름, 빨간 눈, 바닥 물건 삭제)
 'Idle/animations/Idle':('idle',False,False),
 'Idle/animations/Walking':('walk',False,False),
 'Idle/animations/Crouching':('crouch',False,False),
 'Idle/animations/Falling_Back_Death':('death',False,False),
 'Idle/animations/glowing_bright_red_eyes_in_every_frame_already_rai':('grab',True,False),
 'eyes_glow_bright_red/animations/eyes_glow_bright_red_raises_the_staff_in_the_right':('staff_slam',True,False),
 'eyes_glow_bright_red/animations/animation':('staff_sweep',True,False),
 'the_same_elderly_vil/animations/eyes_glow_bright_red_raises_the_left_arm_holding_t':('bell_ring',True,False),
 'same_character_remo/animations/Picking_Up':('pickup_nostaff',True,True),
}
ANIM_E={
 'Idle/animations/Idle':'idle','Idle/animations/Walking':'walk',
 'Idle/animations/standing_still_and_talking_calmly_small_hand_gestu':'talk',
 'Idle/animations/standing_still_lifts_the_walking_staff_slightly_an':'staff_lift',
}
report={}
def build(src,anims,dst,S,extra_red=()):
    for folder,spec in anims.items():
        name,red,clean=(spec,False,False) if isinstance(spec,str) else spec
        jobs=[(name,red)]+([(name+'_red',True)] if name in extra_red else [])
        for nm,rd in jobs:
            got=[]
            for dn in DIRS:
                fs=sorted(glob.glob(f'{src}/{folder}/{dn}/*.png'))
                if not fs: continue
                od=f'{dst}/{nm}/{dn}'; os.makedirs(od,exist_ok=True)
                fr=[]
                for i,fp in enumerate(fs):
                    f=Image.open(fp).convert('RGBA')
                    if clean: f=drop_loose(f)
                    if rd: f=redeyes(f,dn,yellow=(name=='grab'))   # 노란 눈은 잡기에만 나옴 (종의 노란색과 헷갈리지 않게)
                    f=norm(f,S); f.save(f'{od}/{i:02d}.png'); fr.append(f)
                got.append(dn)
                for wd,ed in MIRROR.items():
                    if ed==dn:
                        os.makedirs(f'{dst}/{nm}/{wd}',exist_ok=True)
                        for i,f in enumerate(fr): ImageOps.mirror(f).save(f'{dst}/{nm}/{wd}/{i:02d}.png')
                        got.append(wd)
            report[f'{dst.split("/")[-2]}/{nm}']={'dirs':sorted(got),'frames':len(fs)}
    for dn in DIRS:   # 정지 그림
        fp=f'{src}/Idle/rotations/{dn}.png'
        if os.path.exists(fp):
            os.makedirs(f'{dst}/rotations',exist_ok=True); f=norm(Image.open(fp).convert('RGBA'),S); f.save(f'{dst}/rotations/{dn}.png')
            for wd,ed in MIRROR.items():
                if ed==dn: ImageOps.mirror(f).save(f'{dst}/rotations/{wd}.png')
if __name__=='__main__':
  SRC_U, SRC_E, DST = sys.argv[1:4]
  build(SRC_U,ANIM_U,f'{DST}/harmon_undead/frames',100,extra_red=('idle','walk','crouch'))
  build(SRC_E,ANIM_E,f'{DST}/harmon_elder/frames',84)
  json.dump(report,open(f'{DST}/harmon_undead/frames_index_all.json','w'),ensure_ascii=False,indent=1)
  for k,v in report.items(): print(k,v['frames'],len(v['dirs']),'dirs')
