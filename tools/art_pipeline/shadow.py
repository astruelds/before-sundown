import json
from PIL import Image, ImageDraw
d=json.load(open('하슬_v06_조합배치.json'))
bg=Image.open('sheets/50_하슬_바닥원화.png').convert('RGBA')
teo=Image.open('/tmp/sprite/theo_64.png').convert('RGBA')
P=list(d['placements'])
for fx,fy in [(560,430),(980,330)]:
    P.append({'file':None,'img':teo,'xy':[fx-32,fy-60],'foot_world_xy':[fx,fy],'size':[64,64],'role':'teo'})
def build(shadow):
    im=bg.copy()
    if shadow:
        sh=Image.new('RGBA',im.size,(0,0,0,0)); g=ImageDraw.Draw(sh)
        for p in P:
            x,y=p['foot_world_xy']; w,h=p['size']; r=p.get('role','')
            src=p['file'] or ''
            if r=='teo': g.ellipse((x-14,y-5,x+14,y+4),fill=(20,28,18,110))
            elif '/51/' in src:
                rw=w*0.42; g.ellipse((x-rw+6,y-rw*0.32,x+rw+6,y+rw*0.32+2),fill=(20,28,18,100))
            elif '/02/' in src:
                g.polygon([(p['xy'][0]+4,y-6),(p['xy'][0]+w+16,y-6),(p['xy'][0]+w+16,y+12),(p['xy'][0]+10,y+12)],fill=(20,28,18,100))
            elif '/31/' in src:
                g.rectangle((p['xy'][0]+2,p['xy'][1]+h-2,p['xy'][0]+w+3,p['xy'][1]+h+4),fill=(20,28,18,100))
            else:
                g.ellipse((x-w*0.45+3,y-4,x+w*0.45+3,y+4),fill=(20,28,18,90))
        im.alpha_composite(sh)
    for p in sorted(P,key=lambda p:p['foot_world_xy'][1]):
        s=p['img'] if p['file'] is None else Image.open(p['file']).convert('RGBA')
        im.alpha_composite(s,tuple(p['xy'])) if min(p['xy'])>=0 else im.paste(s,tuple(p['xy']),s)
    return im.crop((240,120,1200,660)).resize((1920,1080),Image.NEAREST).convert('RGB')
a=build(False);b=build(True)
b.save('/home/claude/v06_FHD_shadow.png')
c=Image.new('RGB',(1920,2170),(30,30,34));c.paste(a,(0,0));c.paste(b,(0,1090));c.resize((960,1085),Image.LANCZOS).save('/home/claude/v06_shadow_compare.png')
