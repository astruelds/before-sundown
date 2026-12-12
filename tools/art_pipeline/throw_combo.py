"""무기 던지기 = 무기 세트 대기 첫 프레임 → 빈손 테오 공통 던지기(teo8 throw 7프레임) → 4번째 프레임에서 무기가 돌며 날아감 (2026-12-08)."""
import glob,math,os,sys,numpy as np
from PIL import Image, ImageDraw, ImageFont
R='/home/claude/fantasy/'
T8=R+'assets/characters_pixellab/teo8/sprites/c01/teo/'
D=['south','south-east','east','north-east','north','north-west','west','south-west']
N8={'south':'down','south-east':'down_right','east':'right','north-east':'up_right','north':'up','north-west':'up_left','west':'left','south-west':'down_left'}
ANG={'east':0,'south-east':45,'south':90,'south-west':135,'west':180,'north-west':-135,'north':-90,'north-east':-45}
def foot(im):
    a=np.array(im)[...,3]>0; ys,xs=np.nonzero(a); yb=ys.max(); return int(xs[ys>=yb-3].mean()),yb
def on96(im):
    fx,fy=foot(im); c=Image.new('RGBA',(96,96)); c.alpha_composite(im,(48-fx,79-fy)); return c
def hammer_icon():
    """양면 망치 아이콘: 자루가 머리 가운데를 지난다 (머리는 자루에 수직)."""
    K,(h1,h2),(g1,g2,g3)=(27,14,14),((108,66,52),(144,95,75)),((74,70,72),(154,150,147),(200,198,194))
    big=Image.new('RGBA',(32,32)); d=ImageDraw.Draw(big)
    # 세로로 그린 뒤 45° 돌림: 자루 x=15~16, y=8~30 / 머리 가로 x=7~24, y=3~10
    d.rectangle((14,8,17,30),fill=K); d.rectangle((15,9,16,29),fill=h2); d.line((16,9,16,29),fill=h1)
    d.rectangle((6,2,25,11),fill=K); d.rectangle((7,3,24,10),fill=g2); d.rectangle((7,3,24,4),fill=g3); d.rectangle((7,9,24,10),fill=g1)
    d.rectangle((7,3,8,10),fill=g3); d.rectangle((23,3,24,10),fill=g1)
    return big.rotate(-45,resample=Image.NEAREST,center=(16,16))
def projectile(icon,k):
    sp=Image.open(R+f'assets/fx/throw/spin_{k%6:02d}.png').convert('RGBA')
    ic=icon.rotate(-k*60,resample=Image.NEAREST)
    S=Image.new('RGBA',(36,36)); S.alpha_composite(sp,(3,3)); S.alpha_composite(ic,(2,2)); return S
def build(setdir,icon,out,label):
    font=ImageFont.truetype('/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc',16)
    C=200; frames=[]; durs=[]
    seq=[('idle',0,200)]+[('throw',i,100) for i in range(1,8)]+[('fly',i,80) for i in range(5)]+[('after',0,300)]
    for kind,i,ms in seq:
        S=Image.new('RGBA',(C*8,C+26),(58,72,52,255)); dr=ImageDraw.Draw(S)
        for j,d in enumerate(D):
            cx,cy=j*C+C//2,26+C//2
            if kind=='idle': me=on96(Image.open(sorted(glob.glob(f'{setdir}/idle/{d}/*.png'))[0]).convert('RGBA'))
            elif kind=='throw': me=Image.open(T8+f'throw_{N8[d]}_{i:02d}.png').convert('RGBA')
            else: me=Image.open(T8+f'throw_{N8[d]}_07.png').convert('RGBA')
            S.alpha_composite(me,(cx-48,cy-48))
            # 4번째 프레임(throw_04)부터 무기가 손에서 날아감
            step={('throw',4):0,('throw',5):1,('throw',6):2,('throw',7):3}.get((kind,i))
            if kind=='fly': step=4+i
            if step is not None:
                a=math.radians(ANG[d]); dist=14+step*11
                px=cx+math.cos(a)*dist; py=cy-14+math.sin(a)*dist*0.8
                p=projectile(icon,step); S.alpha_composite(p,(int(px-18),int(py-18)))
            dr.text((j*C+6,2),['남','남동','동','북동','북','북서','서','남서'][j],font=font,fill=(255,255,255))
        dr.text((6,C+4),label,font=font,fill=(255,230,120))
        frames.append(S.convert('RGB')); durs.append(ms)
    frames[0].save(out,save_all=True,append_images=frames[1:],duration=durs,loop=0)
if __name__=='__main__':
    hi=hammer_icon(); hi.save(R+'assets/fx/throw/hammer_icon_32.png')
    build(R+'assets/characters_pixellab/teo_set_axe/frames',Image.open(R+'assets/fx/throw/axe_icon_32.png').convert('RGBA'),'/home/claude/refx/던지기_도끼.gif','도끼 던지기')
    build(R+'assets/characters_pixellab/teo_set_hammer/frames',hi,'/home/claude/refx/던지기_망치.gif','망치 던지기')
