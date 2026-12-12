"""PixelLab 묶음(2026-12-12 원본)을 게임용 프레임으로: 캐릭터 모습마다·동작마다 8방향(빠진 방향은 반대쪽 좌우 반전), 효과 찌꺼기 지우기.
출력: assets/characters_pixellab/<영문이름>/frames/<모습>_<동작>/<방향>/NN.png, rotations_<모습>/, report.json"""
import os,glob,json,re,sys
import numpy as np
from PIL import Image, ImageOps
from scipy.ndimage import label
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../..'))+'/'
RAW=R+'assets/characters_pixellab/pixellab_raw_2026-12-12/'
D=['south','south-east','east','north-east','north','north-west','west','south-west']
MIR={'south-east':'south-west','south-west':'south-east','east':'west','west':'east','north-east':'north-west','north-west':'north-east','south':None,'north':None}
EN={'해의_기사':'sun_knight_v2','젊은여자2':'young_woman2','일반기사':'knight_v2','경비병2':'guard2','경비병':'guard1_v2','떠돌이_상인':'peddler_v2','사제신부':'priest_v2',
    '역참지기':'station_keeper_v2','여관주인':'innkeeper_v2','상점주인':'shopkeeper_v2','마을_할아버지':'grandpa_v2','중년여자':'mid_woman_v2','젊은_여자':'young_woman_v2',
    '중년남자':'mid_man_v2','마을남자2':'villager_man2','마을_할머니':'grandma_v2','마을아이2':'kid2_v2','마을아이1':'kid1_v2','망자하몬':'harmon_undead_v2','마을여자1':'villager_woman1','마을남자1':'villager_man1_v2'}
KEY=[('idle_breathing','breathe'),('Idle','idle'),('walking_with_both_arms_raised','carry_walk'),('Walking','walk'),('walking','walk'),('Running_Jump','run_jump'),('running_in_panic','panic_run'),('Running','run'),('running','run'),
     ('crouching_low_covering','cower'),('Crouching','crouch'),('standing_in_place_and_talking','talk'),('Falling_Back_Death','death'),('Taking_Punch','hurt'),('Picking_Up','pickup'),
     ('crying','cry'),('bowing','bow'),('kneeling','kneel'),('waving_the_arm_toward','beckon'),('waving','wave'),('rubbing_both_hands','rub_hands'),('hammer','hammering'),('knocking','knock'),
     ('extending_right_arm','give'),('extending','give'),('holding_right_arm_out_and_pointing','point'),('holding_right_arm','offer'),('pointing','point'),('raising','raise'),('planting_sword','plant_sword'),
     ('sword_attack','sword_attack'),('attack_animation','spear_attack'),('long_spear','spear_ready'),('straightening','straighten'),('reaching','reach'),('swinging_the_right_arm_low','harvest'),
     ('swinging_the_right_arm_down','strike'),('swinging_the_right_arm_across','strike_side'),('idle_guard','guard'),('back_view','back_walk'),('eyes_glow','red_eyes'),('glowing','red_eyes2'),('animation','anim')]
def key(n):
    for k,v in KEY:
        if k.lower() in n.lower(): return v
    return re.sub('[^a-z]+','_',n.lower())[:16].strip('_')
def clean(im):
    a=np.array(im.convert('RGBA')).astype(int); al=a[...,3]
    blue=(al>0)&(a[...,2]>a[...,0]+30)&(a[...,2]>=a[...,1]); a[blue]=0
    m=a[...,3]>0; lab,n=label(m,structure=np.ones((3,3)))
    if n>1:
        sz=np.bincount(lab.ravel())
        for i in range(1,n+1):
            if sz[i]<10: a[lab==i]=0
    return Image.fromarray(a.astype('uint8'))
def build(kr):
    src=RAW+kr; out=R+f'assets/characters_pixellab/{EN[kr]}/frames'; os.makedirs(out,exist_ok=True)
    rep={'원본묶음':kr,'모습':{},'동작':{}}
    vars_=[v for v in sorted(os.listdir(src)) if os.path.isdir(f'{src}/{v}/rotations')]
    for vi,v in enumerate(vars_):
        tag=f'v{vi}'; rep['모습'][tag]=v
        od=f'{out}/rotations_{tag}'; os.makedirs(od,exist_ok=True)
        for d in D:
            f=f'{src}/{v}/rotations/{d}.png'
            if os.path.exists(f): Image.open(f).save(f'{od}/{d}.png')
            elif MIR[d] and os.path.exists(f'{src}/{v}/rotations/{MIR[d]}.png'): ImageOps.mirror(Image.open(f'{src}/{v}/rotations/{MIR[d]}.png')).save(f'{od}/{d}.png')
        used={}
        for an in sorted(glob.glob(f'{src}/{v}/animations/*/')):
            k=key(os.path.basename(an.rstrip('/'))); used[k]=used.get(k,0)+1; nm=f'{tag}_{k}'+('' if used[k]==1 else str(used[k]))
            r={}
            for d in D:
                fs=sorted(glob.glob(f'{an}{d}/*.png')); flip=False
                if not fs and MIR[d]: fs=sorted(glob.glob(f'{an}{MIR[d]}/*.png')); flip=bool(fs)
                if not fs: r[d]='없음'; continue
                dd=f'{out}/{nm}/{d}'; os.makedirs(dd,exist_ok=True)
                for i,f in enumerate(fs):
                    im=clean(Image.open(f)); im=ImageOps.mirror(im) if flip else im; im.save(f'{dd}/{i:02d}.png')
                r[d]=('반전←'+MIR[d]) if flip else '원본'
            rep['동작'][nm]={'원래이름':os.path.basename(an.rstrip('/')),'방향':r,'장수':len(glob.glob(f'{out}/{nm}/south/*.png')) or len(glob.glob(f'{out}/{nm}/*/*.png'))}
    json.dump(rep,open(f'{out}/report.json','w'),ensure_ascii=False,indent=1)
    return rep
if __name__=='__main__':
    for kr in (sys.argv[1:] or EN):
        rep=build(kr); miss=[n for n,x in rep['동작'].items() if '없음' in x['방향'].values()]
        print(EN[kr],'모습',len(rep['모습']),'동작',len(rep['동작']),'| 8방향 못 채움:',miss)
