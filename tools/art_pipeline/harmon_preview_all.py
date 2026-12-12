# 망자 하몬 모든 동작 x 8방향 미리보기 gif (harmon_attack_seq.json 그대로 재생)
import json, glob, sys
from PIL import Image, ImageDraw, ImageFont
B=sys.argv[1]; OUT=sys.argv[2]
S=json.load(open(f'{B}/harmon_attack_seq.json'))
D=['south','south-east','east','north-east','north','north-west','west','south-west']
ROWS=[('대기','idle'),('걷기(전투)','walk_red'),('내려치기','staff_slam'),('휘두르기','staff_sweep'),('종 치기','bell_ring'),('잡고 물기','bite_attack'),('지팡이 줍기','pickup'),('휘청','crouch_red'),('쓰러짐','death')]
cache={}
def img(a,d,i):
    k=(a,d,i)
    if k not in cache: cache[k]=Image.open(f'{B}/frames/{a}/{d}/{i:02d}.png').convert('RGBA')
    return cache[k]
star=Image.open(f'{B}/fx/hit_star.png'); gs={d:Image.open(f'{B}/fx/staff_ground_{d}.png') for d in D}
fs=glob.glob('/usr/share/fonts/**/*CJK*.tt*',recursive=True); font=ImageFont.truetype(fs[0],13) if fs else None
def seq(key,d):
    e=S[d][key]; L=e['frames'] if isinstance(e,dict) else e
    return [(f.get('anim',key),f['frame'],f['ms'],k,f.get('star',False)) for k,f in enumerate(L)]
TICK=60;T=100;LW=90;C=100;W=LW+C*8;H=20+C*len(ROWS);out=[]
for t in range(T):
    b=Image.new('RGBA',(W,H),(60,72,52,255)); dr=ImageDraw.Draw(b)
    for k,d in enumerate(D): dr.text((LW+k*C+20,3),d,fill=(255,230,120))
    for r,(lab,key) in enumerate(ROWS):
        dr.text((4,20+r*C+42),lab,fill=(255,255,255),font=font)
        for k,d in enumerate(D):
            sq=seq(key,d); tot=sum(x[2] for x in sq); tm=(t*TICK)%tot
            for a,i,ms,idx,st in sq:
                if tm<ms: break
                tm-=ms
            ox,oy=LW+k*C,20+r*C
            if key=='pickup' and idx<3:
                g=gs[d]; b.alpha_composite(g,(ox+50-g.width//2+(12 if 'east' in d else -12 if 'west' in d else 0),oy+86-g.height+(8 if d.startswith('south') else -8 if d.startswith('north') else 0)))
            b.alpha_composite(img(a,d,i),(ox,oy))
            if st:
                p=S[d]['fx'][key.replace('staff_','')+'_hit_star']; b.alpha_composite(star,(ox+p['x']-star.width//2,oy+p['y']-star.height//2))
    out.append(b.convert('RGB'))
out[0].save(OUT,save_all=True,append_images=out[1:],duration=TICK,loop=0)
print('ok')
