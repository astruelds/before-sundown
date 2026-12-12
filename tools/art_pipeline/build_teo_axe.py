import os, glob, json, shutil
from PIL import Image, ImageOps
ns={}; exec(open('/home/claude/man1/build_man1.py').read().split('PLAN={')[0],ns); clean=ns['clean']
D=['south','south-east','east','north-east','north','north-west','west','south-west']
MIR={'south-east':'south-west','south-west':'south-east','east':'west','west':'east','north-east':'north-west','north-west':'north-east'}
A='x/pixel_art_RPG_charac_4/animations/'
def find(pref): return A+[x for x in os.listdir(A) if x.startswith(pref)][0]
PLAN={'idle':(find('Idle'),{}),'walk':(find('Walking'),{}),'run':(find('Running'),{}),
 'guard_raise':(find('raising_both_arms_high_above_the_head_and'),{}),
 'atk1_chop':(find('raising_both_arms_high_above_the_head_then'),{}),
 'atk2_cross':(find('swinging_both_arms_across'),{}),
 'atk3_spin':(find('spinning_around_once'),{}),
 'sk_jump_slam':(find('jumping_up_high'),{}),
 'sk_dash_slash':(find('dashing_forward'),{'skip':['north-west']}),
 'hurt':(find('Taking_Punch'),{}),'death':(find('Falling_Back_Death'),{})}
rep={}
for name,(base,opt) in PLAN.items():
    shutil.rmtree(f'out/{name}',ignore_errors=True); r={}
    for d in D:
        ok=lambda dd: glob.glob(f'{base}/{dd}/*.png') and dd not in opt.get('skip',[])
        if ok(d): src,fl=d,0
        elif d in MIR and ok(MIR[d]): src,fl=MIR[d],1
        else: r[d]='없음'; continue
        os.makedirs(f'out/{name}/{d}',exist_ok=True)
        for i,f in enumerate(sorted(glob.glob(f'{base}/{src}/*.png'))):
            im=clean(Image.open(f)); (ImageOps.mirror(im) if fl else im).save(f'out/{name}/{d}/{i:02d}.png')
        r[d]=('반전 ← '+src) if fl else '원본'
    rep[name]=r
os.makedirs('out/rotations',exist_ok=True)
for d in D: shutil.copy(f'x/pixel_art_RPG_charac_4/rotations/{d}.png',f'out/rotations/{d}.png')
json.dump(rep,open('out/report.json','w'),ensure_ascii=False,indent=1)
for k,v in rep.items(): print(k,[d for d,s in v.items() if s=='없음'])
