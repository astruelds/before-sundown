import json,random
from PIL import Image
d=json.load(open('하슬_v07_조합배치.json'))
W=Image.open(d['background']['file']).convert('RGBA')
teo=Image.open('/tmp/sprite/theo_64.png').convert('RGBA'); tsh=Image.open('sprites/65/teo_shadow.png').convert('RGBA')
def is_grass(px):
    r,g,b=px[:3]; return g>r and g>b
bgpx=W.load(); random.seed(3)
occupied=[]
for p in d['placements']:
    x,y=p['foot_world_xy']; w,h=p['size']; occupied.append((x-w//2-6,y-h,x+w//2+6,y+8))
for a in d['actors_in_camera_only']:
    x,y=a['foot_world_xy']; occupied.append((x-20,y-60,x+20,y+8))
def free(x,y,w,h):
    for (a,b,c,e) in occupied:
        if x<c and x+w>a and y<e and y+h>b: return False
    for dx in (0,w-1):
        for dy in (0,h-1):
            if not is_grass(bgpx[min(x+dx,1919),min(y+dy,1079)]): return False
    return True
decos=[Image.open(f'sprites/30/{i:03d}.png').convert('RGBA') for i in range(1,20)]
weights=[6,6,6,6,4,4, 3,3,3,3, 4,4,4,3, 2,2,2, 2,2]
def with_deco(n):
    im=W.copy(); placed=0; tries=0
    while placed<n and tries<20000:
        tries+=1; s=random.choices(decos,weights)[0]
        x=random.randrange(0,960-s.width); y=random.randrange(0,540-s.height)
        if free(x,y,s.width,s.height): im.alpha_composite(s,(x,y)); placed+=1
    return im
def finish(im):
    def blend(sh,xy):
        a=sh.split()[3].point(lambda v:int(v*0.35)); s2=sh.copy(); s2.putalpha(a); im.alpha_composite(s2,tuple(xy)) if min(xy)>=0 else im.paste(s2,tuple(xy),s2)
    for s in d['shadows']: blend(Image.open(s['file']).convert('RGBA'),s['xy'])
    for a in d['actors_in_camera_only']:
        x,y=a['foot_world_xy']; blend(tsh,(x-tsh.width//2,y-tsh.height//2))
    objs=[(p['foot_world_xy'][1],Image.open(p['file']).convert('RGBA'),p['xy']) for p in d['placements']]
    objs+=[(a['foot_world_xy'][1],teo,a['xy']) for a in d['actors_in_camera_only']]
    for _,s,xy in sorted(objs,key=lambda t:t[0]):
        if min(xy)>=0: im.alpha_composite(s,tuple(xy))
        else: im.paste(s,tuple(xy),s)
    return im.crop((0,0,960,540)).resize((1920,1080),Image.NEAREST).convert('RGB')
finish(with_deco(55)).save('/home/claude/v07_FHD_deco.png')
