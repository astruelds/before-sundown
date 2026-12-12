"""잉크 새 동작 넣기 (2026-12-07): 받은 gif → large/ 원본 프레임 → 0.45배 축소(기존 잉크 팔레트) → 눈 다시 찍기.
사용: python3 ink_add_anim.py 동작이름 방향=gif경로 ..."""
import sys, os, glob, json
import numpy as np
from PIL import Image, ImageSequence
INK='/home/claude/fantasy/assets/characters_pixellab/ink'
sys.path.insert(0,'/home/claude/fantasy/tools/art_pipeline'); sys.path.insert(0,INK)
from shrink_sprite import palette_of, shrink
name=sys.argv[1]; pairs=[a.split('=',1) for a in sys.argv[2:]]
os.chdir(INK)
old=sorted(glob.glob('large/pixellab/**/*.png',recursive=True))
pal=palette_of(old); dark=pal[pal.sum(1).argmin()]
new=[]; durs={}
for d,g in pairs:
    od=f'large/pixellab/Idle/animations/{name}/{d}'; os.makedirs(od,exist_ok=True)
    im=Image.open(g); durs[d]=[]
    for i,f in enumerate(ImageSequence.Iterator(im)):
        p=f'{od}/frame_{i:03d}.png'; f.convert('RGBA').save(p); new.append(p); durs[d].append(f.info.get('duration',200))
for f in new:
    o=f.replace('large/pixellab','pixellab',1); os.makedirs(os.path.dirname(o),exist_ok=True)
    shrink(Image.open(f),0.45,pal,dark).save(o)
_a=sys.argv; sys.argv=[_a[0]]; import ink_eyes; sys.argv=_a
for f in new:
    o=f.replace('large/pixellab','pixellab',1); sm=Image.open(o).convert('RGBA'); ink_eyes.eyes(f,sm); sm.save(o)
# 남쪽 정면 눈: ink_eyes_south.py 를 이 동작의 남쪽 프레임에만
src=open('ink_eyes_south.py').read().replace("sorted(glob.glob('large/pixellab/**/south/*.png',recursive=True))+['large/pixellab/Idle/rotations/south.png']",
  f"sorted(glob.glob('large/pixellab/Idle/animations/{name}/south/*.png'))")
exec(compile(src,'ink_eyes_south','exec'),{'__name__':'x'})
json.dump(durs,open(f'pixellab/Idle/animations/{name}/durations_ms.json','w'))
print(len(new),'frames')
