"""방패 던지기·받기 (사용자 2026-12-12): 테오가 아직 어려서 한 바퀴 돌며 던지고, 돌아온 방패는 반대로 돌며 받는다.
던지기 = 방패 평평하게 든 한 바퀴(3타 원본 0~7장) → 앞을 볼 때 손을 놓음(빈손 teo8 던지기 5·6·7장)
받기   = 빈손 대기 → 방패가 손에 닿는 순간 한 바퀴를 거꾸로(8→0장) → 평평하게 든 대기"""
import glob,math,os,sys,shutil,numpy as np
from PIL import Image, ImageDraw
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../..'))+'/'
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from throw_combo import on96,T8,N8,D,ANG
SF=R+'assets/characters_pixellab/teo_set_shield_flat/frames/'
SPIN=sys.argv[1] if len(sys.argv)>1 else '/home/claude/gs/bak_teo_set_shield_flat_atk3_spin/'
def load(p): return on96(Image.open(p).convert('RGBA'))
def build():
    for d in D:
        sp=[load(f) for f in sorted(glob.glob(f'{SPIN}{d}/*.png'))[:9]]      # 0~8 한 바퀴
        th=[load(T8+f'throw_{N8[d]}_{i:02d}.png') for i in (5,6,7)]
        for nm,seq in (('throw_spin',sp[:8]+th),('catch_spin',[th[-1]]+sp[::-1][:9]+[load(sorted(glob.glob(f'{SF}idle_flat/{d}/*.png'))[0])])):
            out=f'{SF}{nm}/{d}'; os.makedirs(out,exist_ok=True)
            for f in glob.glob(out+'/*.png'): os.remove(f)
            for i,im in enumerate(seq): im.save(f'{out}/{i:02d}.png')
def preview(out,ret=True,dirs=('east','south-east','south')):
    """던지기 → 방패가 돌며 날아가 맞고 → (은·미스릴) 튕겨 돌아와 → 반대로 돌며 받기"""
    ic=Image.open(R+'assets/fx/throw/shield_icon_32.png').convert('RGBA')
    cs=300; G=[];du=[]
    T=[('throw',i,45) for i in range(8)]+[('throw',8+i,80) for i in range(3)]+[('fly',i,40) for i in range(8)]+[('hit',0,90)]
    T+=([('back',i,40) for i in range(8)]+[('catch',i,45) for i in range(11)]) if ret else [('drop',i,60) for i in range(7)]
    T+=[('end',0,400)]
    for kind,i,ms in T:
        S=Image.new('RGBA',(cs*len(dirs),cs),(58,72,52,255))
        for k,d in enumerate(dirs):
            a=math.radians(ANG[d]); ux,uy=math.cos(a),math.sin(a)*0.8; c=cs//2; dist=110
            tgf=sorted(glob.glob(R+'assets/characters_pixellab/harmon_undead/frames/idle/*/*.png'))
            OPP={'east':'west','west':'east','south':'north','north':'south','south-east':'north-west','north-west':'south-east','south-west':'north-east','north-east':'south-west'}
            tg=Image.open(sorted(glob.glob(R+f'assets/characters_pixellab/harmon_undead/frames/idle/{OPP[d]}/*.png'))[0]).convert('RGBA')
            C=Image.new('RGBA',(cs,cs)); C.alpha_composite(tg,(int(c+ux*dist-tg.width/2),int(c+uy*dist-tg.height/2)))
            if kind=='throw': me=Image.open(sorted(glob.glob(f'{SF}throw_spin/{d}/*.png'))[i])
            elif kind=='catch': me=Image.open(sorted(glob.glob(f'{SF}catch_spin/{d}/*.png'))[i])
            elif kind=='end': me=Image.open(sorted(glob.glob(f'{SF}{"idle_flat" if ret else "throw_spin"}/{d}/*.png'))[0 if ret else -1])
            else: me=Image.open(sorted(glob.glob(f'{SF}throw_spin/{d}/*.png'))[-1])
            me=me.convert('RGBA'); C.alpha_composite(me,(c-48,c-60))
            sh=None
            if kind=='fly': q=(i+1)/8; sh=(c+ux*(20+(dist-34)*q),c-12+uy*(20+(dist-34)*q)-14*math.sin(math.pi*q),i*60)   # 살짝 포물선
            if kind=='hit': sh=(c+ux*(dist-14),c-12+uy*(dist-14),0)
            if kind=='back': q=1-(i+1)/9; sh=(c+ux*(20+(dist-34)*q),c-12+uy*(20+(dist-34)*q)-14*math.sin(math.pi*q),-i*60)
            if kind=='drop':   # 맞고 튕겨 앞(테오 쪽)으로 작은 포물선 그리며 바닥에
                q=min(1,(i+1)/5); bx=dist-14-22*q; y0=c-12+uy*(dist-14); y1=c+14+uy*bx
                sh=(c+ux*bx,y0+(y1-y0)*q-12*math.sin(math.pi*q),(0 if q>=1 else -i*50))
            if kind=='end' and not ret: sh=(c+ux*(dist-36),c+14+uy*(dist-36),0)
            if sh:
                im=ic.rotate(sh[2],resample=Image.NEAREST)
                if (kind=='drop' and i>=4) or kind=='end': im=ic.resize((32,16),Image.NEAREST); sh=(sh[0],sh[1]+8,0)   # 바닥에 눕힘
                C.alpha_composite(im,(int(sh[0]-16),int(sh[1]-16)))
                if kind=='hit':
                    imp=Image.open(R+'assets/fx/impact/impact.png').convert('RGBA'); C.alpha_composite(imp,(int(sh[0]-imp.width/2),int(sh[1]-imp.height/2)))
            S.alpha_composite(C,(k*cs,0))
        G.append(S.resize((S.width*2,S.height*2),Image.NEAREST).convert('RGB')); du.append(ms)
    G[0].save(out,save_all=True,append_images=G[1:],duration=du,loop=0)
if __name__=='__main__':
    build()
    preview('/home/claude/gs/방패_던지기_돌아옴_은미스릴.gif',True)
    preview('/home/claude/gs/방패_던지기_떨어짐_나무철판.gif',False)
