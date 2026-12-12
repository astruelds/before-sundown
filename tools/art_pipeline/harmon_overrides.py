# PixelLab에서 방향 하나만 다시 뽑은 동작으로 교체 (빨간 눈·캔버스 100·좌우 반전 짝도 함께)
#   python3 harmon_overrides.py <harmon_undead 폴더> <anim> <dir> <gif> [--fix-staff-gold]
import sys, os
from PIL import Image, ImageOps
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from build_harmon import redeyes, norm, MIRROR
base,anim,d,gif=sys.argv[1:5]; fixgold='--fix-staff-gold' in sys.argv
STAFF={(154,106,46),(108,66,52),(144,95,75),(192,152,117)}
def fix_gold(f):
    """지팡이가 종 색(9a6a2e)으로 나온 것을 원래 나무색으로. 길쭉한 덩어리만 (종은 작아서 제외)"""
    p=f.load(); w,h=f.size; seen=set()
    for y in range(h):
        for x in range(w):
            if (x,y) in seen or not p[x,y][3] or p[x,y][:3] not in STAFF: continue
            st=[(x,y)]; seen.add((x,y)); comp=[]
            while st:
                a,b=st.pop(); comp.append((a,b))
                for dx in(-1,0,1):
                    for dy in(-1,0,1):
                        u,v=a+dx,b+dy
                        if 0<=u<w and 0<=v<h and (u,v) not in seen and p[u,v][3] and p[u,v][:3] in STAFF: seen.add((u,v)); st.append((u,v))
            xs=[a for a,_ in comp]; ys=[b for _,b in comp]
            sw,sh=max(xs)-min(xs)+1,max(ys)-min(ys)+1
            if max(sw,sh)>=6 and max(sw,sh)>=2*min(sw,sh):   # 길쭉하면 지팡이 (종은 동그래서 제외)
                for a,b in comp:
                    if p[a,b][:3] in ((154,106,46),(192,152,117)): p[a,b]=(144,95,75,255)
    return f
im=Image.open(gif); od=f'{base}/frames/{anim}/{d}'; os.makedirs(od,exist_ok=True)
fr=[]
for i in range(im.n_frames):
    im.seek(i); f=im.convert('RGBA')
    if fixgold: f=fix_gold(f)
    f=norm(redeyes(f,d),100); f.save(f'{od}/{i:02d}.png'); fr.append(f)
PAIRS=dict(MIRROR); PAIRS.update({v:k for k,v in MIRROR.items()})   # 서쪽 계열을 받으면 동쪽 계열을 만듦
for wd,ed in PAIRS.items():
    if ed==d:
        os.makedirs(f'{base}/frames/{anim}/{wd}',exist_ok=True)
        for i,f in enumerate(fr): ImageOps.mirror(f).save(f'{base}/frames/{anim}/{wd}/{i:02d}.png')
os.makedirs(f'{base}/pixellab_raw',exist_ok=True)
import shutil
dst=f'{base}/pixellab_raw/{anim}_{d}.gif'
if os.path.abspath(gif)!=os.path.abspath(dst): shutil.copy(gif,dst)
print(anim,d,len(fr))
