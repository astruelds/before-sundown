"""마을 남자1: 쓸 만한 동작만 골라 8방향 채우기 (빠진 방향은 반대쪽 좌우 반전), 효과 찌꺼기 지우기."""
import os, glob, json
import numpy as np
from PIL import Image, ImageOps
from scipy.ndimage import label
X='x'; OUT='out'
D=['south','south-east','east','north-east','north','north-west','west','south-west']
MIR={'south-east':'south-west','south-west':'south-east','east':'west','west':'east','north-east':'north-west','north-west':'north-east'}
def clean(im):
    a=np.array(im.convert('RGBA')).astype(int)
    r,g,b,al=a[...,0],a[...,1],a[...,2],a[...,3]
    blue=(al>0)&(b>r+30)&(b>=g)            # 파란 번개 효과
    a[blue]=0
    m=a[...,3]>0
    lab,n=label(m,structure=np.ones((3,3)))
    if n>1:
        sizes=np.bincount(lab.ravel()); 
        for i in range(1,n+1):
            if sizes[i]<10: a[lab==i]=0      # 작은 반짝이 조각
    return Image.fromarray(a.astype('uint8'))
PLAN={  # 이름: (캐릭터 폴더, 동작 폴더)
 'plain_idle':('Idle','Idle'),
 'club_idle':('young_village_man_s','idle_breathing'),
 'club_walk':('young_village_man_s','walking'),
 'club_strike':('young_village_man_s','swinging_the_right_arm_down_hard_in_front_striking'),
 'sickle_harvest':('young_village_farmer','swinging_the_right_arm_low_from_side_to_side_harve')}
report={}
for name,(ch,an) in PLAN.items():
    rep={}
    for d in D:
        src=d; flip=False
        fs=sorted(glob.glob(f'{X}/{ch}/animations/{an}/{d}/*.png'))
        if not fs:
            src=MIR[d]; flip=True; fs=sorted(glob.glob(f'{X}/{ch}/animations/{an}/{src}/*.png'))
        if not fs: rep[d]='없음'; continue
        od=f'{OUT}/{name}/{d}'; os.makedirs(od,exist_ok=True)
        for i,f in enumerate(fs):
            im=clean(Image.open(f))
            if flip: im=ImageOps.mirror(im)
            im.save(f'{od}/{i:02d}.png')
        rep[d]=('반전 ← '+src) if flip else '원본'
    report[name]=rep
for ch,tag in [('young_village_man_s','club'),('young_village_farmer','sickle'),('Idle','plain')]:
    od=f'{OUT}/rotations_{tag}'; os.makedirs(od,exist_ok=True)
    for d in D: Image.open(f'{X}/{ch}/rotations/{d}.png').save(f'{od}/{d}.png')
json.dump(report,open(f'{OUT}/report.json','w'),ensure_ascii=False,indent=1)
print(json.dumps(report,ensure_ascii=False,indent=1))
