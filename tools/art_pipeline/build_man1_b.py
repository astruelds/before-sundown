import os, glob, json, shutil
from PIL import Image, ImageOps
import importlib.util
spec=importlib.util.spec_from_file_location('b','build_man1.py'); src=open('build_man1.py').read().split('PLAN={')[0]
ns={}; exec(src,ns); clean=ns['clean']
D=['south','south-east','east','north-east','north','north-west','west','south-west']
MIR={'south-east':'south-west','south-west':'south-east','east':'west','west':'east','north-east':'north-west','north-west':'north-east'}
P='y1/Idle/animations/'; C='y2/young_village_man_s/animations/'
PLAN={
 'plain_walk':(P+'Walking',None),
 'plain_talk':(P+'standing_in_place_and_talking_one_hand_gesturing',None),
 'plain_run':(P+'running_in_panic_body_leaning_forward_arms_flailin',None),
 'plain_cower':(P+'crouching_low_covering_the_head_with_both_arms_tre',None),
 # 쓰러지기: 남·남동·동은 좋음. 남서는 몽둥이가 사라져서 남동 반전으로, 북은 몽둥이가 꼿꼿이 서서 일단 제외, 북서도 몽둥이 사라짐 → 제외
 'club_fall':(C+'Falling_Back_Death',{'south':'south','south-east':'south-east','east':'east','south-west':('south-east',1),'west':('east',1)}),
 # 웅크리기(맞기 대용): 동·북·남서 좋음. 남은 몽둥이 번짐, 북서는 몽둥이 사라짐
 'club_crouch':(C+'Crouching',{'east':'east','north':'north','south-west':'south-west','south-east':('south-west',1),'west':('east',1)})}
rep={}
for name,(base,pick) in PLAN.items():
    shutil.rmtree(f'out/{name}',ignore_errors=True); r={}
    for d in D:
        if pick is None:
            src,fl=(d,0) if glob.glob(f'{base}/{d}/*.png') else (MIR.get(d),1)
        else:
            if d not in pick: r[d]='없음'; continue
            v=pick[d]; src,fl=(v,0) if isinstance(v,str) else v
        fs=sorted(glob.glob(f'{base}/{src}/*.png')) if src else []
        if not fs: r[d]='없음'; continue
        os.makedirs(f'out/{name}/{d}',exist_ok=True)
        for i,f in enumerate(fs):
            im=clean(Image.open(f)); (ImageOps.mirror(im) if fl else im).save(f'out/{name}/{d}/{i:02d}.png')
        r[d]=('반전 ← '+src) if fl else '원본'
    rep[name]=r
R=json.load(open('out/report.json')); R.update(rep)
R['plain_run']['loop_ko']='0~2프레임은 서 있다가 출발 → 처음 한 번만, 달리는 동안은 3~8 반복'
R['plain_cower']['loop_ko']='0~4 웅크림 → 5~8 반복하며 떨기 (좌우 1px)'
R['club_fall']['note_ko']='북·북서·북동은 빠짐 (북은 누운 뒤 몽둥이가 꼿꼿이 섬, 북서는 몽둥이가 사라짐). 마지막 프레임 = 누운 채 그대로'
R['club_crouch']['note_ko']='맞기 대신 몸을 웅크려 피하는 동작으로. 남(몽둥이가 번짐)·북서(몽둥이 사라짐)·북동 빠짐'
json.dump(R,open('out/report.json','w'),ensure_ascii=False,indent=1)
print(json.dumps(rep,ensure_ascii=False))
