"""테오 찌르기(punch_right)에 무기 붙이기 v2 (2026-12-07).
- 오른손 고르기: 남=화면 왼쪽 손, 북=화면 오른쪽 손 (등을 보이므로), 그 밖=바라보는 쪽으로 가장 나간 손
- 칼 각도: 준비 프레임은 칼끝이 위로 든 '쉬는 각도', 찌르는 프레임(peak)에서 바라보는 방향으로 돌고, 그 뒤 유지
사용: python3 weapon_attach.py 출력.gif [anchors.json]"""
import sys, math, json, glob
from PIL import Image, ImageOps
sys.path.insert(0,'/home/claude/fantasy/assets/characters_pixellab/teo8')
import importlib.util
spec=importlib.util.spec_from_file_location('att','/home/claude/fantasy/assets/characters_pixellab/teo8/attach.py'); att=importlib.util.module_from_spec(spec)
src=open('/home/claude/fantasy/assets/characters_pixellab/teo8/attach.py').read().split('import sys,glob')[0]
exec(src,att.__dict__)
T='/home/claude/teo8/sprites/c01/teo'
FACING={'right':0,'down_right':45,'down':90,'up_right':-45,'up':-90}
REST={'right':-50,'down_right':-60,'down':-135,'up_right':-70,'up':-80}   # 남쪽: 칼끝을 바깥 위(화면 왼쪽 위)로 — 얼굴을 가리지 않게   # 칼끝이 위로 (바닥에 닿지 않게)
BEHIND={'up','up_right'}
def frames(act,d): return [Image.open(f).convert('RGBA') for f in sorted(glob.glob(f'{T}/{act}_{d}_[0-9]*.png'))]
def pick(frames,d):
    C=[att.hand_cands(f) for f in frames]
    cx=[ (f.getbbox()[0]+f.getbbox()[2])/2 for f in frames]
    fa=math.radians(FACING[d]); fx,fy=math.cos(fa),math.sin(fa)
    def ok(i,c):
        if d=='down': return c[0]<=cx[i]+1
        if d=='up': return c[0]>=cx[i]-1
        return True
    sc=[(max((c[0]*fx+c[1]*fy for c in cs if ok(i,c)),default=-1e9),i) for i,cs in enumerate(C)]
    peak=max(sc)[1]; pk=max([c for c in C[peak] if ok(peak,c)],key=lambda c:c[0]*fx+c[1]*fy)
    out=[None]*len(frames); out[peak]=pk
    for rng in (range(peak+1,len(frames)),range(peak-1,-1,-1)):
        prev=pk
        for i in rng:
            cs=[c for c in C[i] if ok(i,c)]
            if cs: prev=min(cs,key=lambda c:math.dist(c,prev)); out[i]=prev
    # 오른손이 안 보이는 프레임은 가장 가까운 프레임의 손 자리를 쓴다 (칼이 가운데 떠 있지 않게)
    have=[i for i,o in enumerate(out) if o is not None]
    for i in range(len(out)):
        if out[i] is None: out[i]=out[min(have,key=lambda j:(abs(j-i),j))]
    return out,peak
def angle(i,peak,d,n=8):
    if i>=n-2:   # 끝 두 프레임은 쉬는 각도로 돌아감 (남쪽은 바깥쪽으로 돌도록 짧은 쪽으로)
        r=REST[d]+(360 if d=='down' else 0); return FACING[d]+(r-FACING[d])*(i-(n-3))/2
    if i>=peak: return FACING[d]
    t=max(0,(i-(peak-2))/2)   # 찌르기 두 프레임 전부터 돌기 시작
    r=REST[d]+(360 if d=='down' else 0)
    return r+(FACING[d]-r)*t
def attach2(im,h,ang,behind,short=False):
    '''남·북으로 찌를 때는 칼이 화면 앞뒤로 향하므로 길이를 60%로 줄여 보이게 (바닥까지 닿지 않게)'''
    s,(px,py)=att.sword()
    if short:
        k=0.6; s=s.resize((s.width,round(s.height*k)),Image.NEAREST); py=round(py*k)
    big=Image.new('RGBA',(80,80)); big.paste(s,(40-px,40-py)); r=big.rotate(-(ang+90),resample=Image.NEAREST,center=(40,40))
    out=Image.new('RGBA',im.size)
    if behind: out.alpha_composite(r,(int(h[0])-40,int(h[1])-40)); out.alpha_composite(im)
    else: out.alpha_composite(im); out.alpha_composite(r,(int(h[0])-40,int(h[1])-40))
    return out
def build(act='punch_right'):
    res={}; anchors={}
    for d in FACING:
        fs=frames(act,d); hs,peak=pick(fs,d); out=[]
        for i,(f,h) in enumerate(zip(fs,hs)):
            a=angle(i,peak,d,len(fs)); out.append(attach2(f,h,a,d in BEHIND,short=(d in ('down','up') and i>=peak-1)))
        res[d]=out; anchors[d]={'peak_frame':peak,'hand':[[round(h[0],1),round(h[1],1)] for h in hs],'angle_deg':[round(angle(i,peak,d,len(fs)),1) for i in range(len(fs))],'weapon_behind_body':d in BEHIND}
    for a,b in {'left':'right','down_left':'down_right','up_left':'up_right'}.items(): res[a]=[ImageOps.mirror(f) for f in res[b]]
    return res,anchors
if __name__=='__main__':
    res,anchors=build()
    json.dump(anchors,open(sys.argv[2] if len(sys.argv)>2 else '/dev/null','w'),indent=1)
    pos={'up_left':(0,0),'up':(1,0),'up_right':(2,0),'left':(0,1),'right':(2,1),'down_left':(0,2),'down':(1,2),'down_right':(2,2)}
    n=max(len(v) for v in res.values()); G=[]
    for t in range(n):
        S=Image.new('RGBA',(288,288),(90,110,70,255))
        for d,(x,y) in pos.items(): S.alpha_composite(res[d][min(t,len(res[d])-1)],(x*96,y*96))
        G.append(S.resize((864,864),Image.NEAREST))
    G[0].save(sys.argv[1],save_all=True,append_images=G[1:],duration=[110]*(n-1)+[600],loop=0,disposal=2)
    s=Image.new('RGBA',(288*n,288)); [s.alpha_composite(g.resize((288,288),Image.NEAREST),(i*288,0)) for i,g in enumerate(G)]; s.save(sys.argv[1].replace('.gif','_strip.png'))
