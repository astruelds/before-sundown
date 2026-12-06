import sys,math,glob
sys.path.insert(0,'/home/claude/pack_tools')
from attach import track, hand_cands
from PIL import Image
T='/home/claude/teo8/sprites/c01/teo'
FACE={'right':0,'down_right':45,'down':90,'up_right':-45,'up':-90,'left':180,'down_left':135,'up_left':-135}
BEHIND={'up','up_right','up_left'}  # 뒷모습 세 방향: 방패는 몸 너머(뒤에 그림)
FRONT_BLOCK=set()  # 북쪽 막기: 남쪽과 같은 자리, 몸 앞에 (방패 안쪽이 보임)
def frames(act,d): return [Image.open(f).convert('RGBA') for f in sorted(glob.glob(f'{T}/{act}_{d}_[0-9]*.png'))]
SKIN=(0xfa,0xba,0x8e)
def hand_on_top(c,im,hx,hy,r=5):
    a=im.load(); W,H=im.size; keep=set()
    for y in range(max(0,int(hy)-r),min(H,int(hy)+r+1)):
        for x in range(max(0,int(hx)-r),min(W,int(hx)+r+1)):
            if a[x,y][3] and a[x,y][:3]==SKIN: keep.add((x,y))
    ring=set()
    for (x,y) in keep:
        for dx in(-1,0,1):
            for dy in(-1,0,1):
                n=(x+dx,y+dy)
                if 0<=n[0]<W and 0<=n[1]<H and n not in keep and a[n][3] and sum(a[n][:3])<200: ring.add(n)
    cp=c.load()
    for p in keep|ring: cp[p]=a[p]
def compose(act,shield,dirs=('down','down_right','right','up_right','up')):
    out={}
    for d in dirs:
        fr=frames(act,d); hands,_=track(fr,d)
        fa0=math.radians(FACE[d]); fx,fy=math.cos(fa0),math.sin(fa0)
        if act=='block':
            prev=None; hs=[]
            for f,h in zip(fr,hands):
                cs=hand_cands(f)
                b=f.getbbox(); bc=((b[0]+b[2])/2,(b[1]+b[3])/2)
                if cs: c=max(cs,key=lambda c:c[0]*fx+c[1]*fy)
                else: c=None
                if d=='right' and (c is None or c[0]<bc[0]): c=(b[2]-5,b[1]+26)
                if d=='left' and (c is None or c[0]>bc[0]): c=(b[0]+5,b[1]+26)
                if c: hs.append((c[0],c[1],0)); prev=hs[-1]
                else: hs.append(prev or h)
            hands=hs
            # 2026-12-04: 쉬는 자리(왼손, 허리 아래)에서 막는 자리로 한 번에 옮긴다
            W=[0,0,0,0.35,0.75,1,1,1,1]
            side={'down':1,'down_right':1,'right':0,'up_right':-1,'up':-1,'down_left':1,'left':0,'up_left':-1}[d]
            # 막는 자리는 마지막 프레임에서 정하고, 몸(bbox)에 붙여 고정한다 (흔들림 없음)
            bl=fr[-1].getbbox(); cxl=(bl[0]+bl[2])/2
            gx_off=hands[-1][0]-cxl; gy_off=hands[-1][1]-bl[3]
            if d in ('down','up'):  # 남·북: 몸 가운데, 남쪽 막는 높이
                fs=frames(act,'down'); bs=fs[-1].getbbox()
                cs=hand_cands(fs[-1]); gs=max(cs,key=lambda c:c[1]) if cs else ((bs[0]+bs[2])/2,bs[3]-30)
                gx_off=0; gy_off=gs[1]-bs[3]
            out_h=[]
            # 남·북·북동: 처음 자리와 막는 자리를 화면에 고정 (몸이 흔들려도 방패는 안 흔들림)
            fixed = d in ('down','up','up_right','up_left')
            if fixed:
                b0=fr[0].getbbox(); cx0=(b0[0]+b0[2])/2
                rest_fix=(cx0+side*11, b0[3]-21)
                if d in ('down','up'):
                    sd=frames(act,'down'); bsl=sd[-1].getbbox()
                    g_fix=((bsl[0]+bsl[2])/2, bsl[3]+gy_off)
                    if d=='up':  # 머리 기준으로 남쪽과 같은 높이
                        bul=fr[-1].getbbox(); g_fix=((bul[0]+bul[2])/2, bul[1]+(g_fix[1]-bsl[1]))
                else:
                    g_fix=(cxl-gx_off-7, bl[3]+gy_off) if d=='up_right' else (cxl+gx_off, bl[3]+gy_off)  # 북동: 왼손(화면 왼쪽)으로
            for i,f in enumerate(fr):
                b=f.getbbox(); cx=(b[0]+b[2])/2
                rest=(cx+side*11+(8 if d=='right' else 0)-(8 if d=='left' else 0), b[3]-21)
                g=(cx+gx_off, b[3]+gy_off)
                if fixed: rest,g=rest_fix,g_fix
                w=W[i] if i<len(W) else 1
                out_h.append((rest[0]*(1-w)+g[0]*w, rest[1]*(1-w)+g[1]*w, 0))
            hands=out_h
            if d in ('up','up_left','up_right'):
                # 뒷모습: 들어 올린 팔 쪽 허리 아래 → 그 팔 끝(앞쪽 위)으로 한 번에, 몸 뒤에 그려 가장자리만 보이게
                bl=fr[-1].getbbox(); cs=hand_cands(fr[-1])
                if d=='up' or not cs: gx,gy=(bl[0]+17, bl[1]+27)
                else: gx,gy=cs[0]
                sd=-1 if (d=='up' or gx<(bl[0]+bl[2])/2) else 1
                gx+=sd*3; gy-=3
                b0=fr[0].getbbox(); rx,ry=((b0[0]+b0[2])/2+sd*11, b0[3]-21)
                hands=[]
                for i in range(len(fr)):
                    w=W[i] if i<len(W) else 1
                    hands.append((rx*(1-w)+gx*w, ry*(1-w)+gy*w, 0))
        sh=Image.open(f'/home/claude/equip/shields/{shield}/{d}.png').convert('RGBA')
        sb=sh.getbbox(); sc=((sb[0]+sb[2])//2,(sb[1]+sb[3])//2)
        fa=math.radians(FACE[d])
        res=[]
        for im,(hx,hy,_) in zip(fr,hands):
            off={'up_right':7,'up':4}.get(d,3)
            if act=='block' and d in ('up','up_left','up_right'): off=0
            x=int(hx+off*math.cos(fa))-sc[0]; y=int(hy+off*math.sin(fa))-sc[1]+3
            c=Image.new('RGBA',im.size)
            if d in BEHIND and not (act=='block' and d in FRONT_BLOCK): c.alpha_composite(sh,(x,y)) if 0<=x and 0<=y else c.paste(sh,(x,y),sh); c.alpha_composite(im)
            else:
                c.alpha_composite(im); c.paste(sh,(x,y),sh) if x<0 or y<0 else c.alpha_composite(sh,(x,y))
                if d in ("right","left"): hand_on_top(c,im,hx,hy)
            res.append(c)
        out[d]=res
    return out
def compass(out,path,dur=100,hold_last=0):
    pos={'up_left':(0,0),'up':(1,0),'up_right':(2,0),'left':(0,1),'right':(2,1),'down_left':(0,2),'down':(1,2),'down_right':(2,2)}
    src={k:v for k,v in {'up_left':('up_right',1),'left':('right',1),'down_left':('down_right',1)}.items() if k not in out}
    n=max(len(v) for v in out.values()); G=[]
    for t in range(n):
        S=Image.new('RGBA',(288,288),(90,110,70,255))
        for k,(cx,cy) in pos.items():
            s,m=src.get(k,(k,0)); fr=out[s][min(t,len(out[s])-1)]
            if m: fr=fr.transpose(Image.FLIP_LEFT_RIGHT)
            S.alpha_composite(fr,(cx*96,cy*96))
        G.append(S.resize((576,576),Image.NEAREST))
    d=[dur]*(n-1)+[dur+hold_last]
    G[0].save(path,save_all=True,append_images=G[1:],duration=d,loop=0,disposal=2)
if __name__=='__main__':
    act,shield,path=sys.argv[1:4]
    compass(compose(act,shield),path,hold_last=600)
