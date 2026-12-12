import numpy as np, os
"""공격 확인 gif: 게임 박자 + 공격선(휙) + 타격 2프레임 중 첫 장에 충격 표시 + 앞에 선 망자 (2026-12-08)."""
import glob,json,math,sys
from PIL import Image, ImageDraw, ImageFont
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../..'))+'/'
import os,sys
F=R+os.environ.get('SET','assets/characters_pixellab/teo_set_axe/frames')
_HJ=json.load(open(F+'/hit_frames.json')); HF=_HJ['hit']; TM=_HJ.get('thrust_multi',{}).get('frames',{})
T=json.load(open(R+'data/weapons.json'))['combo']['frame_timing']
SL=json.load(open(R+'assets/fx/slash/slash.json'))
font=ImageFont.truetype('/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc',16)
D=['south','south-east','east','north-east','north','north-west','west','south-west']
KO=['남','남동','동','북동','북','북서','서','남서']
ANG={'east':0,'south-east':45,'south':90,'south-west':135,'west':180,'north-west':-135,'north':-90,'north-east':-45}
OPP={d:D[(i+4)%8] for i,d in enumerate(D)}
IMP=Image.open(R+'assets/fx/impact/impact.png'); IMPH=Image.open(R+'assets/fx/impact/impact_heavy.png')
LN=os.environ.get('LINE','axe')
THRUST_DY={'south-east':10,'south-west':10}
WTRAIL=True
THRUST_REACH=3   # 찌르기 판정 = 칼끝 바로 앞 (12-08엔 28px → 12-12 사용자: 너무 멀다, 칼끝과 일치)   # 찌르기 판정을 가슴 높이로 (사용자 2026-12-08)
CFG={'atk1_chop':('atk1',LN+'_mid_1',IMP),'atk2_cross':('atk2',LN+'_mid_2',IMP),'atk3_spin':('atk3',LN+'_mid_3',IMP),'atk3_thrust':('atk3',LN+'_mid_3',IMP),
     'atk1_thrust':('atk1',LN+'_mid_1',IMP),'atk1_sweep':('atk1',LN+'_mid_1',IMP),'atk2_back':('atk2',LN+'_mid_2',IMP),
     'atk4_kick':(None,LN+'_mid_1',IMPH),
     'sk_jump_slam':(None,LN+'_mid_1',IMPH),'sk_dash_slash':(None,LN+'_mid_2',IMP)}
def seq(a,d):
    CM=_HJ.get('custom_ms',{}).get(a,{}).get(d)
    if CM:   # 사용자가 고른 프레임 순서
        L=_HJ.get('lunge',{}).get(a,{}).get(d) or []
        return [(i,CM[i] if i<len(CM) else 70) for i in range(max(len(CM),len(L)))]
    MU=_HJ.get('multi',{}).get(a,{}).get(d)
    if MU:   # 3타 두 번: 70ms, 맞는 두 장 90ms
        hs=MU['hits']; n=len(glob.glob(f'{F}/{a}/{d}/*.png')); L=_HJ.get('lunge',{}).get(a,{}).get(d) or []
        return [(i,MU.get('hold_ms',90) if any(i in (x,x+1) for x in hs) else MU.get('ms',70)) for i in range(max(n,len(L)))]
    if a=='atk4_kick':   # 달려가기 60ms, 차기 70ms, 맞는 두 장 90ms
        h=HF[a][d]; n=len(glob.glob(f'{F}/{a}/{d}/*.png')); return [(i,60 if i<4 else (90 if i in (h,h+1) else 70)) for i in range(n)]
    if LN=='sword' and a in ('atk1_chop','atk2_cross'):   # 대검 1·2타: 가운데 한 장 뺀 그림 그대로, 준비 35ms·맞음 60+50·마무리 45ms(끝에서 둘째 장 건너뜀)
        h=HF[a][d]; n=len(glob.glob(f'{F}/{a}/{d}/*.png'))
        nd=d in _HJ.get('nodup',{}).get(a,[])
        o=[(i,(25 if a=='atk2_cross' else 35)) for i in range(h)]+([(h,90)] if nd else [(h,60),(h+1,50)])+[(i,45) for i in range(h+(1 if nd else 2),n) if i!=n-2 or nd]
        return o
    h=HF[a][d]; key=CFG[a][0]; base=T[key] if key else [[i,70] for i in range(9)]
    out=[]
    for i,ms in base:
        out.append((i+1 if i>h else i,ms))
        if i==h: out.append((h+1,60))
    if not any(i==h for i,_ in base): out+= [(h,60),(h+1,60)]; out.sort()
    LG=_HJ.get('lunge',{}).get(a,{}).get(d)
    if LG and len(LG)>len(out): out=out+[(k,70) for k in range(max(i for i,_ in out)+1,max(i for i,_ in out)+1+len(LG)-len(out))]
    if a=='atk3_thrust' and d in TM:
        n=len(glob.glob(f'{F}/{a}/{d}/*.png')); return [(i,110 if i in TM[d]['hits'] else 80) for i in range(n)]
    if a=='atk3_thrust':
        n=len(glob.glob(f'{F}/{a}/{d}/*.png'))
        out=[(i,ms) for i,ms in out if i<n]
        if h+2<n and not any(i==h+2 for i,_ in out): out.append((h+2,60)); out.sort()
        out=[(i,60 if i in (h,h+1,h+2) else ms) for i,ms in out]
    if a=='atk3_thrust': out=[(i,ms*2) for i,ms in out]   # 찌르기는 2배 느리게 (2026-12-08)
    return out
def target(d):
    fs=sorted(glob.glob(R+f'assets/characters_pixellab/harmon_undead/frames/idle/{OPP[d]}/*.png'))
    return Image.open(fs[0]).convert('RGBA')
MODE=None; JIT=0; POW=3; REACT=None; KD=None
_SR={}
def sword_reach(a,d):
    """맞는 장(첫 타)의 칼끝이 바라보는 쪽으로 몸 가운데에서 얼마나 나가 있나(px)"""
    if (a,d) in _SR: return _SR[(a,d)]
    import numpy as np
    sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from weapon_ref_fill import mmask as _mm
    h=(TM[d]['hits'][0] if (a=='atk3_thrust' and d in TM) else HF[a][d])
    ang=math.radians(ANG[d]); u=np.array([math.cos(ang),math.sin(ang)*0.8]); u/=np.linalg.norm(u)
    fl=sorted(glob.glob(f'{F}/{a}/{d}/*.png')); r=0.0
    rng=[h] if a=='atk3_thrust' else range(h,len(fl))   # 베기: 맞는 장부터 끝까지 칼끝이 가장 멀리 간 곳 = 공격 부위 (사용자 2026-12-12)
    for k in rng:
        im=np.array(Image.open(fl[k]).convert('RGBA')); pp=np.argwhere(_mm(im))[:,::-1].astype(float)
        if len(pp): r=max(r,float(((pp-np.array([im.shape[1]/2,im.shape[0]/2]))@u).max()))
    r=r or 40.0
    _SR[(a,d)]=r; return r
def react(tg,ux,uy,p):
    """임시 맞는 동작(몬스터 Taking Punch 그림이 오기 전): 맞은 반대쪽으로 몸을 젖히고 살짝 찌그러졌다가 돌아옴. p=경직 진행 0~1"""
    import numpy as np
    k=1.0 if p<0.35 else 0.5+0.5*math.cos(math.pi*(p-0.35)/0.65)
    M=tg.width//2; P=Image.new('RGBA',(tg.width+2*M,tg.height+2*M)); P.paste(tg,(M,M))
    ys,xs=np.nonzero(np.array(tg)[...,3]); fx,fy=M+(xs.min()+xs.max())/2,M+ys.max()   # 발 = 돌리는 중심
    side=(1 if ux>0.2 else (-1 if ux<-0.2 else 0))
    if side: P=P.rotate(-14*k*side,center=(fx,fy),resample=Image.NEAREST)
    sy=1-0.10*k*(1 if side==0 else 0.5); sx=1+0.06*k
    Q=P.resize((round(P.width*sx),round(P.height*sy)),Image.NEAREST)
    O=Image.new('RGBA',P.size); O.paste(Q,(round(fx-fx*sx+ux*4*k),round(fy-fy*sy+uy*3*k)))
    return O,M,M
# 타격 세기 단계: 맞은 쪽 HP를 얼마나 줄였나(피해 ÷ 최대 HP) → 불꽃·고리 크기 (사용자 2026-12-12)
POW_STEPS=[(0.00,1),(0.05,2),(0.10,3),(0.20,4),(0.35,5)]   # 단계 번호
SPARK={1:0.67,2:0.97,3:1.41,4:2.06,5:3.0}; RING_PX={k:round(9*v) for k,v in SPARK.items()}   # 처음 크기 기준 1단계 2/3배 ~ 5단계 3배, 단계마다 약 1.46배 (사용자 2026-12-12)
def pow_of(ratio):
    v=POW_STEPS[0][1]
    for th,sc in POW_STEPS:
        if ratio>=th: v=sc
    return v
def implode(S,x,y):
    """맞기 직전 0.04초: 고리가 점으로 줄고 줄기가 밖에서 안으로, 빛 점이 작게 (사용자 2026-12-12 타격감)"""
    d=ImageDraw.Draw(S,'RGBA')
    r=RING_PX[POW]; wd=2 if POW>=4 else 1
    d.ellipse([x-r,y-r,x+r,y+r],outline=(240,232,200,210),width=wd)
    for k in range(12):
        t=math.radians(k*30+8); d.line([(x+math.cos(t)*r*2.3,y+math.sin(t)*r*2.3),(x+math.cos(t)*r*1.35,y+math.sin(t)*r*1.35)],fill=(240,232,200,180),width=wd)
    q=1 if POW<4 else 2; d.ellipse([x-q,y-q,x+q,y+q],fill=(255,250,225,255))
def flash(im):
    px=im.load(); out=im.copy(); po=out.load()
    for y in range(im.height):
        for x in range(im.width):
            p=px[x,y]
            if p[3]>0: po[x,y]=tuple(int(p[i]*0.35+255*0.65) for i in range(3))+(p[3],)
    return out
def cell(a,d,j,h,cs=240,show=True):
    S=Image.new('RGBA',(cs,cs),(58,72,52,255)); c=cs//2
    ang=math.radians(ANG[d]); ux,uy=math.cos(ang),math.sin(ang)
    sk=CFG[a][1]
    if sk not in SL: sk=sk[:-1]+'2'      # 방패는 3타 선이 없음 → 2타 선
    rad=SL[sk]['radius_px']
    tg=target(d)
    MU=_HJ.get('multi',{}).get(a,{}).get(d)
    HITS=TM[d]['hits'] if (a=='atk3_thrust' and d in TM) else (MU['hits'] if MU else [h])
    if j in HITS and MODE not in ('implode','noflash'): tg=flash(tg)
    _rx=_ry=0
    if REACT is not None: tg,_rx,_ry=react(tg,ux,uy,REACT)
    if KD is not None:   # 날아가 넘어짐·일어남 (render_feel이 정함)
        _rx=_ry=0
        if KD['f'] is not None:
            dfl=sorted(glob.glob(R+f'assets/characters_pixellab/harmon_undead/frames/death/{OPP[d]}/*.png')); tg=Image.open(dfl[KD['f']]).convert('RGBA')
    elif a=='atk4_kick' and j>h:   # 일반 몹은 넘어짐 (사용자 2026-12-08)
        dfl=sorted(glob.glob(R+f'assets/characters_pixellab/harmon_undead/frames/death/{OPP[d]}/*.png')); tg=Image.open(dfl[min(j-h-1,len(dfl)-1)]).convert('RGBA'); _rx=_ry=0
    kb=(2 if j in (h+1,h+2) else 0) if not (a=='atk3_thrust' and d in TM) else (6 if j>TM[d]['hits'][-1] else 0)
    if MU: kb=(6 if j>MU['hits'][-1] else (2 if j>MU['hits'][0] else 0))
    if a=='atk4_kick': kb=min(max(j-h,0)*4,16)
    if KD is not None: kb=KD['back']
    ex=THRUST_REACH if (a=='atk3_thrust' and d in TM) else 0
    LG=_HJ.get('lunge',{}).get(a,{}).get(d)        # 몸이 앞으로 나갔다 돌아옴(그림이 아니라 위치로)
    off=LG[j] if LG and j<len(LG) else 0; pk=max(LG) if LG else 0
    pcx,pcy=c+ux*off,c+uy*0.8*off
    dd_=(pk+38+kb) if a=='atk4_kick' else (rad+8+kb+ex)
    if LN=='sword' and a in ('atk1_chop','atk2_cross','atk3_thrust'):   # 검: 맞는 장의 칼끝에 적 몸 앞면이 닿게 (사용자 2026-12-12)
        dd_=max(40,sword_reach(a,d)+(tg.width*0.18 if a!='atk3_thrust' else tg.width*0.22))/math.hypot(ux,uy*0.8)+kb   # 너무 붙지 않게 최소 40px
    tx=int(c+ux*dd_-(tg.width-2*_rx)/2)-_rx+(JIT if MODE=='stun' else 0); ty=int(c+uy*dd_*0.8-(tg.height-2*_ry)/2)-_ry-(KD['lift'] if KD else 0)
    _fl=sorted(glob.glob(f'{F}/{a}/{d}/*.png')); me=Image.open(_fl[min(j,len(_fl)-1)]).convert('RGBA')
    mx,my=int(round(pcx-me.width/2)),int(round(pcy-me.height/2))
    if WTRAIL and a.startswith(('atk','sk_')) and j>0:
        # 무기 움직임 선: 앞 2장~지금 장의 칼날 위 점들(끝·3/4·1/2)을 이어 선으로 (사용자 2026-12-08)
        import numpy as np
        from PIL import ImageDraw as _ID
        sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from weapon_ref_fill import mmask as _mm
        fl=sorted(glob.glob(f'{F}/{a}/{d}/*.png')); fl=fl+[fl[-1]]*20
        def pts(fr):   # (손잡이, 각도, 길이)
            ar=np.array(Image.open(fr).convert('RGBA')); ar[ar[...,3]<200]=0   # 그림에 넣은 옅은 잔상은 빼고
            m=_mm(ar); q=np.argwhere(m)[:,::-1].astype(float)
            if len(q)<4: return None
            ctr=np.array([me.width/2,me.height*0.55]); dd=np.hypot(*(q-ctr).T)
            tip=q[dd.argmax()]; grip=q[dd.argmin()]; v=tip-grip
            return (grip,math.atan2(v[1],v[0]),float(np.hypot(*v)))
        wt=Image.new('RGBA',me.size)
        for back,al in ():   # 무기 잔상 없앰 (사용자 2026-12-12), 선만 남김
            if j-back<0: continue
            pv=np.array(Image.open(fl[j-back]).convert('RGBA')); mk=_mm(pv)
            gg=np.zeros_like(pv); gg[mk]=(225,235,240,int(255*al)); wt.alpha_composite(Image.fromarray(gg))
        kp=np.array(wt); kp[np.array(me)[...,3]>0,3]=0; me=Image.alpha_composite(Image.fromarray(kp),me)
        P=[pts(fl[k]) for k in range(max(j-2,0),j+1)]
        P=[x for x in P if x is not None]
        SPD0=_HJ.get('spin_dir',{}).get(a,{}).get(d)
        MU0=_HJ.get('multi',{}).get(a,{}).get(d)
        TRN=_HJ.get('spin_turns',{}).get(a,{}).get(d)
        if SPD0 is not None and MU0 and (len(MU0['hits'])>=2 or TRN):
            # 몸을 돌며 두 번 치는 동작: 몸 둘레 원을 따라 도는 이동선 (맞는 장마다 정면을 지나도록, 두 바퀴) (사용자 2026-12-12)
            SPD=SPD0 or 1; fa=math.radians(ANG[d]); nfr0=len(glob.glob(f'{F}/{a}/{d}/*.png'))
            if TRN: h1=MU0['hits'][0]; angf=lambda i: fa+SPD*TRN*2*math.pi*(i-h1)/(nfr0-1)   # 전체 동안 TRN바퀴, 맞는 장에서 정면
            else: h1,h2=MU0['hits'][:2]; angf=lambda i: fa+SPD*2*math.pi*(i-h1)/(h2-h1)
            al_=np.array(me)[...,3]>0; ys_,xs_=np.nonzero(al_); cx_,cy_=xs_.mean(),ys_.mean()+4
            RR=38; sc=4; L=Image.new('RGBA',(me.width*sc,me.height*sc)); dr=_ID.Draw(L)
            nfr=len(glob.glob(f'{F}/{a}/{d}/*.png'))
            if 0<j<nfr:
                for fr_,al,w in ((1.0,235,2),(0.86,170,2),(0.72,110,1)):
                    seg=[]
                    for t in np.linspace(max(j-2.2,0),j,18):
                        an=angf(t); seg.append(((cx_+math.cos(an)*RR*fr_)*sc,(cy_+math.sin(an)*RR*fr_*0.62)*sc))
                    for s_ in range(len(seg)-1):
                        tt=(s_+1)/(len(seg)-1); dr.line([seg[s_],seg[s_+1]],fill=(235,242,246,int(al*(0.2+0.8*tt))),width=w*sc)
            L=L.resize(me.size,Image.LANCZOS); la=np.array(L); la[...,3]=np.where(la[...,3]>40,la[...,3],0)
            # 몸 뒤로 지나가는 부분(위쪽 반원)은 몸에 가리게
            me=Image.alpha_composite(Image.fromarray(la),me)
            P=[]
        LINE_OK=not (LN=='shield' and a not in ('atk3_spin','sk_whirl')) and a!='atk4_kick'   # 방패는 옆으로 도는 동작에만 선 (사용자 2026-12-08)
        if LINE_OK and len(P)>=2:
            # 칼이 손잡이를 중심으로 돌아간 길 그대로: 앞 장→이 장 각도를 휘두르는 쪽으로 이어 원호로 (사용자 2026-12-12 붉은 선 그림)
            arcs=[]
            SPD=_HJ.get('spin_dir',{}).get(a,{}).get(d)
            if SPD is not None:   # 몸을 돌며 휘두르는 동작: 이동선을 한 방향으로만 돌게 (사용자 2026-12-12)
                if not SPD:
                    allp=[pts(fl[k]) for k in range(len(glob.glob(f'{F}/{a}/{d}/*.png')))]; allp=[x for x in allp if x]
                    tot=sum((q[1]-p_[1]+math.pi)%(2*math.pi)-math.pi for p_,q in zip(allp[:-1],allp[1:])); SPD=1 if tot>=0 else -1
                    _HJ['spin_dir'][a][d]=SPD
            for (g0,a0,l0),(g1,a1,l1) in zip(P[:-1],P[1:]):
                da=(a1-a0+math.pi)%(2*math.pi)-math.pi
                if SPD and da*SPD<0 and abs(da)>math.radians(60): da+=2*math.pi*SPD   # 크게 거꾸로일 때만 돌아가는 쪽으로 (작게 거꾸로는 그대로)
                for t in np.linspace(0,1,8)[:-1] if arcs else np.linspace(0,1,8)[:-1]:
                    arcs.append((g0+(g1-g0)*t,a0+da*t,l0+(l1-l0)*t))
            g,a_,l_=P[-1]; arcs.append((g,a_,l_))
            span=sum(abs(((P[k+1][1]-P[k][1]+math.pi)%(2*math.pi))-math.pi) for k in range(len(P)-1))
            sc=4; L=Image.new('RGBA',(me.width*sc,me.height*sc)); dr=_ID.Draw(L)
            if span>math.radians(12):
              for i,(fr_,al,w) in enumerate(((1.0,235,2),(0.8,170,2),(0.6,110,1))):
                seg=[tuple(((gg+np.array([math.cos(aa),math.sin(aa)])*ll*fr_)*sc).tolist()) for gg,aa,ll in arcs]
                n=len(seg)
                for s_ in range(n-1):
                    t=(s_+1)/(n-1); dr.line([seg[s_],seg[s_+1]],fill=(235,242,246,int(al*(0.25+0.75*t))),width=w*sc)
            L=L.resize(me.size,Image.LANCZOS)
            la=np.array(L); la[...,3]=np.where(la[...,3]>40,la[...,3],0); la[np.array(me)[...,3]>0,3]=0
            me=Image.alpha_composite(Image.fromarray(la),me)
    _mv=LG if LG else (TM[d]['body_offset_px'] if (a=='atk3_thrust' and d in TM) else None)
    if _mv and 0<j<len(_mv) and _mv[j]-_mv[j-1]>4:   # 빠르게 나가는 장: 몸 뒤에 이동 방향 직선 3줄 살짝 (사용자 2026-12-08)
        import numpy as np
        dl=_mv[j]-_mv[j-1]; al_=np.array(me)[...,3]>0; ys_,xs_=np.nonzero(al_)
        bx,by=mx+xs_.mean(),my+ys_.mean(); hh=(ys_.max()-ys_.min()); vv=np.array([ux,uy*0.8]); vv/=np.linalg.norm(vv); nn=np.array([-vv[1],vv[0]])
        LL=Image.new('RGBA',S.size); dr_=ImageDraw.Draw(LL)
        for side,ln,al in ((-0.28,1.0,60),(0.02,1.3,75),(0.3,0.9,55)):   # 옆 이동선 투명도 50% (사용자 2026-12-12)
            st=np.array([bx,by])+nn*side*hh-vv*hh*0.32; en=st-vv*(dl*ln+8)
            dr_.line([tuple(st),tuple(en)],fill=(236,240,232,al),width=1)
        S.alpha_composite(LL)
    if False and LG and j>0 and off-LG[j-1]>4:   # 몸 잔상 — 사용자 요청으로 끔 (2026-12-08, 밤에 이상함)
        import numpy as np
        dl=off-LG[j-1]
        for fr,al,tn in ((1.0,0.35,0.6),(0.66,0.5,0.45),(0.33,0.65,0.3)):
            g=np.array(me).astype(float); g[...,:3]=g[...,:3]*(1-tn)+np.array([210,224,206])*tn; g[...,3]*=al
            gi=Image.fromarray(g.clip(0,255).astype(np.uint8)); S.alpha_composite(gi,(int(round(mx-ux*dl*fr)),int(round(my-uy*0.8*dl*fr))))
    layers=[(ty+tg.height,tg,tx,ty),(my+me.height,me,mx,my)]
    for _,im,x,y in sorted(layers,key=lambda t:t[0]): S.alpha_composite(im,(x,y))
    if show:
        k=(lambda hh:{hh-1:0,hh:1,hh+1:2}.get(j))(min(HITS,key=lambda x:abs(x-j))) if a not in ('atk3_thrust','atk4_kick') else None
        tr=None
        if k is not None:
            tr=Image.open(R+f'assets/fx/slash/slash_{sk}_{k}.png').convert('RGBA').rotate(-ANG[d],resample=Image.NEAREST)
            S.alpha_composite(tr,(int(pcx)-tr.width//2,int(pcy)-tr.height//2))
        if j in HITS:
            import numpy as np
            # 몬스터 몸(가운데 몸통 높이)과 공격선이 겹치는 곳 = 타격 위치
            tm=np.zeros((cs,cs),bool); ta=np.array(tg)[...,3]>0
            ys,xs=np.nonzero(ta); y0,y1=ys.min(),ys.max(); band=(np.arange(tg.height)[:,None]>=y0+(y1-y0)*0.25)&(np.arange(tg.height)[:,None]<=y0+(y1-y0)*0.7)
            ta=ta&band
            tm[max(ty,0):ty+tg.height,max(tx,0):tx+tg.width]=ta[max(-ty,0):cs-ty,max(-tx,0):cs-tx][:tm[max(ty,0):ty+tg.height,max(tx,0):tx+tg.width].shape[0],:tm[max(ty,0):ty+tg.height,max(tx,0):tx+tg.width].shape[1]]
            yy,xx=np.mgrid[0:cs,0:cs]; dist=np.hypot(xx-pcx,yy-pcy); aa=np.degrees(np.arctan2(yy-pcy,xx-pcx))-ANG[d]; aa=(aa+180)%360-180
            tl=(dist>=rad*0.65)&(dist<=rad)&(np.abs(aa)<=SL[sk]['arc_deg']/2)
            ov=tm&tl
            if a=='atk4_kick' and tm.any(): ov=tm   # 발차기: 몸통 가운데
            def _hitpt():   # 맞는 몸 쪽: 몸통 띠 중 테오 쪽 겉면에서 몸 가운데로 40% 들어간 곳 (사용자 2026-12-12)
                if a=='atk3_thrust':   # 찌르기: 칼끝 (+THRUST_REACH)
                    sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from weapon_ref_fill import mmask as _mm
                    pp=np.argwhere(_mm(np.array(me)))[:,::-1].astype(float)
                    if len(pp):
                        uu=np.array([ux,uy*0.8]); uu/=np.linalg.norm(uu); pr=(pp-np.array([me.width/2,me.height/2]))@uu
                        tx_,ty_=pp[pr.argmax()]; return my+ty_+THRUST_DY.get(d,0)+uu[1]*THRUST_REACH, mx+tx_+uu[0]*THRUST_REACH
                q=np.argwhere(tm)
                if not len(q): return (c,c)
                pr=(q[:,1]-pcx)*ux+(q[:,0]-pcy)*uy*0.8
                fp=q[pr<=pr.min()+3].mean(0); cm=q.mean(0); hp_=fp+(cm-fp)*0.4
                return hp_[0],hp_[1]
            if MODE=='implode' and (ov.any() or a=='atk3_thrust'):
                py,px_=_hitpt()
                implode(S,px_,py); S.alpha_composite(me,(mx,my)); return S   # 테오는 효과 위에 (몸과 겹치지 않게)
            if ov.any() or a=='atk3_thrust':
                py,px_=_hitpt()
                if a=='atk3_thrust' and j in HITS:
                    # 칼끝 = 테오 그림의 쇠 픽셀 중 바라보는 쪽으로 가장 먼 점
                    sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from weapon_ref_fill import mmask as _mm
                    mm=_mm(np.array(me)); pp=np.argwhere(mm)[:,::-1].astype(float)
                    if len(pp):
                        uu=np.array([ux,uy*0.8]); uu/=np.linalg.norm(uu); pr=(pp-np.array([me.width/2,me.height/2]))@uu
                        tx_,ty_=pp[pr.argmax()]; px_,py=mx+tx_,my+ty_
                        py+=THRUST_DY.get(d,0)
                if a=='atk3_thrust':
                    angd=math.degrees(math.atan2(uy*0.8,ux))
                    stk=Image.open(R+'assets/fx/thrust/thrust_streak.png').convert('RGBA').rotate(-angd,expand=True,resample=Image.NEAREST)
                    L_=Image.open(R+'assets/fx/thrust/thrust_streak.png').width; uu2=np.array([ux,uy*0.8]); uu2/=np.linalg.norm(uu2)
                    px_,py=px_+uu2[0]*THRUST_REACH,py+uu2[1]*THRUST_REACH   # 뾰족한 끝 = 판정점
                    cxs,cys=px_-uu2[0]*L_/2,py-uu2[1]*L_/2
                    S.alpha_composite(stk,(int(round(cxs-stk.width/2)),int(round(cys-stk.height/2))))
                    im=Image.open(R+'assets/fx/thrust/thrust_pierce.png').convert('RGBA').rotate(-angd,expand=True,resample=Image.NEAREST)
                else: im=CFG[a][2]
                SP=SPARK.get(POW,1.4)
                im=im.resize((max(1,round(im.width*SP)),max(1,round(im.height*SP))),Image.NEAREST)
                if MODE!='noflash': S.alpha_composite(im,(int(round(px_-im.width/2)),int(round(py-im.height/2))))   # 불꽃은 맞은 첫 0.06초만 (잔상 없게)
                if a!='atk3_thrust': S.alpha_composite(me,(mx,my))   # 테오는 효과 위에

    return S
def render(chain,out,dirs=D,idle_ms=500,Z=2):
    tl={d:[] for d in dirs}
    for d in dirs:
        for a in chain:
            h=HF[a][d]
            for j,ms in seq(a,d): tl[d].append((a,j,h,ms))
        tl[d].append(('idle',0,-9,idle_ms))
    cuts=sorted(set(sum([[sum(x[3] for x in tl[d][:k+1]) for k in range(len(tl[d]))] for d in dirs],[])))
    G=[];du=[];prev=0;cs=300 if ('atk3_thrust' in chain or 'atk4_kick' in chain) else 240
    ex0=THRUST_REACH if chain==['atk3_thrust'] else 0
    for t in cuts:
        S=Image.new('RGBA',(cs*len(dirs),cs+24),(58,72,52,255)); dr=ImageDraw.Draw(S)
        for i,d in enumerate(dirs):
            acc=0
            for a,j,h,ms in tl[d]:
                if acc<=prev<acc+ms: break
                acc+=ms
            if a=='idle':
                me=Image.open(sorted(glob.glob(f'{F}/'+os.environ.get('IDLE','idle')+f'/{d}/*.png'))[0]).convert('RGBA')

                # 대기 자세로 다시 그리기
                C=Image.new('RGBA',(cs,cs),(58,72,52,255)); tg=target(d); ang=math.radians(ANG[d]); rad=SL['axe_mid_1']['radius_px']
                tx=int(cs/2+math.cos(ang)*(rad+8+ex0)-tg.width/2); ty=int(cs/2+math.sin(ang)*(rad+8+ex0)*0.8-tg.height/2)
                for _,im,x,y in sorted([(ty+tg.height,tg,tx,ty),(cs//2+me.height//2,me,cs//2-me.width//2,cs//2-me.height//2)],key=lambda q:q[0]): C.alpha_composite(im,(x,y))
            else: C=cell(a,d,j,h,cs)
            S.alpha_composite(C,(i*cs,24)); dr.text((i*cs+6,2),KO[D.index(d)],font=font,fill=(255,255,255))
        G.append(S.resize((S.width*Z//2*1,S.height*Z//2*1),Image.NEAREST).convert('RGB')); du.append(max(t-prev,20)); prev=t
    G[0].save(out,save_all=True,append_images=G[1:],duration=du,loop=0)
FEEL={'normal':{'stop_ms':100,'stun_ms':300,'shake':(2,28,140)},'heavy':{'stop_ms':150,'stun_ms':450,'shake':(3,40,260)},'crit':{'stop_ms':200,'stun_ms':500,'shake':(4,49,430)}}
DMG_RATIO={'atk1_chop':0.06,'atk1_thrust':0.06,'atk2_cross':0.09,'atk2_back':0.09,'atk3_spin':0.14,'atk3_thrust':0.14,'atk4_kick':0.22}
KD_T={'fly':260,'lie':700,'up':360}   # 날아감 → 누움 → 일어남 (ms)
def kd_state(e):
    """마지막 가장 센 공격 뒤 e ms: 뒤로 날아가 넘어지고, HP가 남으면 일어남 (사용자 2026-12-12)"""
    F_,L_,U_=KD_T['fly'],KD_T['lie'],KD_T['up']; BACK=48
    if e<F_:
        q=e/F_; return {'f':min(5,1+int(q*5)),'back':round(BACK*(1-(1-q)**2)),'lift':round(16*math.sin(math.pi*q))}
    if e<F_+L_: return {'f':6,'back':BACK,'lift':0}
    if e<F_+L_+U_:
        q=(e-F_-L_)/U_; return {'f':[5,4,3,1][min(3,int(q*4))],'back':BACK,'lift':0}
    return {'f':None,'back':BACK,'lift':0}
def render_feel(chain,d,out,kinds=None,Z=3,cs=None,ratios=None,knockdown=True):
    if cs is None: cs=440 if (knockdown and chain[-1]=='atk4_kick') else 300
    """타격감 미리보기 한 방향: 축소(0.04초)→맞음(흰 번쩍·충격)→함께 멈춤(역경직)→맞은 쪽만 더 굳음(경직, 떨림)→화면 흔들림"""
    global MODE,JIT,POW,REACT,KD
    ev=[]   # (a,j,h,ms,mode,shake_start)
    for a in chain:
        h=HF[a][d]; MU=_HJ.get('multi',{}).get(a,{}).get(d)
        hits=TM[d]['hits'] if (a=='atk3_thrust' and d in TM) else (MU['hits'] if MU else [h])
        kd=(kinds or {}).get(a,'heavy' if a in ('atk3_spin','atk3_thrust','atk4_kick') else 'normal'); fe=FEEL[kd]
        for j,ms in seq(a,d):
            if j in hits:
                ev.append((a,j,h,40,'implode',None))
                ev.append((a,j,h,fe['stop_ms'],'hit',fe)); continue
            if j-1 in hits: continue          # 두 장 멈춤은 stop_ms로 대신
            ev.append((a,j,h,ms,None,None))
    KDT=sum(KD_T.values())
    ev.append(('idle',0,-9,(KDT+300) if (knockdown and chain[-1]=='atk4_kick') else 500,None,None))
    G=[];du=[];shakes=[];t=0;kd0=None
    for a,j,h,ms,mode,fe in ev:
        if mode=='hit': shakes.append((t,fe))
        if mode=='hit' and knockdown and a=='atk4_kick': kd0=t+fe['stop_ms']
        # 맞은 쪽 경직 떨림: 마지막 맞음 뒤 stun_ms 동안
        step=20 if any(t0<=t<t0+max(f['shake'][2],f['stun_ms']) for t0,f in shakes) else ms
        k=0
        while k<ms:
            dt=min(step,ms-k); tt=t+k
            MODE=mode; JIT=0; POW=pow_of((ratios or DMG_RATIO).get(a,0.1))
            st=[(t0,f) for t0,f in shakes if t0<=tt<t0+f['stun_ms']]
            REACT=None
            KD=kd_state(tt-kd0) if (kd0 is not None and tt>=kd0) else None
            hs_=[t0 for t0,f in shakes if t0<=tt<t0+f['stun_ms']]
            if hs_ and mode!='implode' and KD is None:
                t0=max(hs_); f=[f for tq,f in shakes if tq==t0][0]; REACT=(tt-t0)/f['stun_ms']
            if mode=='hit' and k>=60: MODE='noflash'   # 흰 번쩍은 맞은 첫 0.06초만
            if st and mode is None: MODE='stun'; JIT=(1 if (tt//40)%2 else -1)
            if a=='idle' and kd0 is not None:   # 찬 자리에 선 채로, 적은 넘어졌다 일어남
                la=chain[-1]; C=cell(la,d,seq(la,d)[-1][0],HF[la][d],cs)
            elif a=='idle':
                C=Image.new('RGBA',(cs,cs),(58,72,52,255)); me=Image.open(sorted(glob.glob(f'{F}/'+os.environ.get('IDLE','idle')+f'/{d}/*.png'))[0]).convert('RGBA')
                C.alpha_composite(me,(cs//2-me.width//2,cs//2-me.height//2))
            else:
                C=cell(a,d,j,h,cs)
                if mode=='hit' and k==0: pass
            ox=oy=0
            for t0,f in shakes:
                A,hz,dur=f['shake']; e=tt-t0
                if 0<=e<dur:
                    amp=A*(1-e/dur)**2; ph=2*math.pi*hz*e/1000
                    ox+=amp*0.5*math.sin(ph*1.3); oy+=amp*math.sin(ph)
            F2=Image.new('RGBA',C.size,(40,52,38,255)); F2.alpha_composite(C,(int(round(ox)),int(round(oy))))
            G.append(F2.resize((cs*Z,cs*Z),Image.NEAREST).convert('RGB')); du.append(dt); k+=dt
        t+=ms
    MODE=None; JIT=0; POW=3; REACT=None; KD=None
    G[0].save(out,save_all=True,append_images=G[1:],duration=du,loop=0)
if __name__=='__main__':
    O='/home/claude/refx/'
    for a,nm in [('atk1_chop','1타'),('atk2_cross','2타'),('atk3_spin','3타'),('sk_jump_slam','도약내려찍기'),('sk_dash_slash','달려베기')]:
        render([a],O+f'충격_{nm}.gif')
    render(['atk1_chop','atk2_cross','atk3_spin'],O+'충격_연속3타.gif',idle_ms=700)
