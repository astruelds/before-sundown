"""휘두르기 궤적(휙~ 선) 만들기 (2026-12-07). 무기별 공격 인정 범위(반지름·각도)와 같은 크기의 초승달 선.
오른쪽(0°)을 향한 그림으로 만들고, 게임에서 커서 방향으로 돌린다. 3프레임: 그어짐(앞 60%) → 다 그어짐 → 사라짐(얇아지고 흐려짐).
색: 공통 색의 #fff8dc(가운데) · #eeeeea · #c8c6c2(가장자리). 픽셀 그대로(부드럽게 하지 않음)."""
import json, math, os
from PIL import Image
OUT='/home/claude/fantasy/assets/fx/slash'
W=json.load(open('/home/claude/fantasy/data/weapons.json'))['types']
C=[(255,248,220),(238,238,234),(200,198,194)]
PAL={'normal':[(255,248,220),(238,238,234),(200,198,194)],      # 머리 빛, 몸, 안쪽 그림자
     'crit':[(255,248,220),(242,196,46),(236,40,32)]}            # 치명타: 흰빛 → 금 → 붉은 안쪽
def trail(r_px,arc,progress=1.0,thick=4,fade=1.0,kind='normal'):
    """세련된 초승달: 바깥 원 r, 두께가 꼬리(가늘게) → 머리 쪽 65%에서 가장 두껍고 → 끝에서 다시 뾰족.
    안쪽에 가는 속도선 2줄(머리 쪽 절반). 3색 그라데이션(바깥 가장자리 = 가장 밝음)."""
    C=PAL[kind]; W=thick*1.6
    S=r_px*2+16; im=Image.new('RGBA',(S,S)); px=im.load(); cx=cy=S//2
    a0=-arc/2; a1=arc/2; head=a0+(a1-a0)*progress
    def width(t):                      # t: 0 꼬리 → 1 머리
        pk=0.65
        f=(t/pk) if t<pk else max(0,(1-t)/(1-pk))
        return W*(f**0.8)*fade
    for y in range(S):
        for x in range(S):
            dx,dy=x-cx,y-cy; d=math.hypot(dx,dy); a=math.degrees(math.atan2(dy,dx))
            if not (a0<=a<=head): continue
            t=(a-a0)/max(1e-6,(a1-a0)); w=width(t)
            alpha_t=min(1,0.25+0.75*t)*fade
            if r_px-w<=d<=r_px and w>=0.6:
                k=(r_px-d)/max(w,1e-6)
                col=C[0] if k<0.28 else (C[1] if k<0.72 else C[2])
                px[x,y]=col+(int(235*alpha_t),)
            else:
                # 속도선 2줄: 초승달 안쪽, 머리 쪽 35%~85%
                for j,(off,lo,hi) in enumerate(((w+2.5,0.35,0.85),(w+5.5,0.5,0.8))):
                    if lo<=t<=hi and abs(d-(r_px-off))<0.55:
                        px[x,y]=C[1]+(int(150*alpha_t*(1-j*0.3)),)
    return im
def thrust(len_px,width_px,progress=1.0,fade=1.0):
    im=Image.new('RGBA',(len_px+8,width_px+8)); px=im.load(); cy=(width_px+8)//2
    for x in range(int(len_px*progress)):
        t=x/len_px; w=max(1,round(width_px*(0.3+0.7*t)*fade/2))
        for y in range(cy-w,cy+w+1):
            col=C[0] if abs(y-cy)<w*0.4 else C[1]
            px[x+4,y]=col+(int(255*(0.3+0.7*t)*fade),)
    return im
if __name__=='__main__':
    import glob
    for f in glob.glob(f'{OUT}/*.png'): os.remove(f)
    os.makedirs(OUT,exist_ok=True); meta={}
    CB=json.load(open('/home/claude/fantasy/data/weapons.json'))['combo']['steps']
    for k,t in W.items():
        if 'range_m' not in t: continue
        steps=CB if not k.startswith(('starter','shield')) else CB[:2]
        for st in steps:
            r=round(t['range_m']*32*st['reach_mult']); arc=t.get('arc_deg_by_step',{}).get(str(st['n']),st['arc_deg']); th=5 if r<40 else 6 if r<52 else 8
            if st['n']==3: th+=2
            for kind in ('normal','crit'):
                fr=[trail(r,arc,0.6,th,kind=kind),trail(r,arc,1.0,th,kind=kind),trail(r,arc,1.0,th,fade=0.55,kind=kind)]
                suf='' if kind=='normal' else '_crit'
                for i,f in enumerate(fr):
                    f=f.convert('RGBA'); f.putalpha(f.getchannel('A').point(lambda v:round(v*0.3)))   # 진하기 30% (사용자 2026-12-12)
                    f.save(f'{OUT}/slash_{k}_{st["n"]}{suf}_{i}.png')
            meta[f'{k}_{st["n"]}']={'frames':3,'radius_px':r,'arc_deg':arc,'center':[fr[0].width//2,fr[0].height//2]}
    json.dump(meta,open(f'{OUT}/slash.json','w'),ensure_ascii=False,indent=1); print(len(meta),'lines')
