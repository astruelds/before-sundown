from PIL import Image
from collections import deque
SHIRT=['ead0af','ecc6a0','c09875']   # 밝은, 중간, 어두운
TIERS=[('천옷',None),
 ('가죽옷',['d8a878','c08a5a','9a6a40']),
 ('소가죽 갑옷',['caa060','a87a3a','7e5626']),
 ('멧돼지 가죽 갑옷',['c2704a','9a4c30','6e3220']),
 ('늑대 가죽 갑옷',['a69a8a','7e7266','5a5048']),
 ('변이 짐승 가죽 갑옷',['8a62a8','64447e','442c58']),
 ('성수 가죽 갑옷',['55525e','3a3742','25222c'])]
def hx(c): return '%02x%02x%02x'%c[:3]
def rgb(h): return tuple(int(h[i:i+2],16) for i in (0,2,4))+(255,)
def shirt_mask(im,min_size=10):
    a=im.load(); W,H=im.size; seen=set(); keep=set(); comps=[]
    for y in range(H):
        for x in range(W):
            if (x,y) in seen or not a[x,y][3] or hx(a[x,y]) not in SHIRT: continue
            q=deque([(x,y)]); seen.add((x,y)); comp=[]
            while q:
                cx,cy=q.popleft(); comp.append((cx,cy))
                for dx in(-1,0,1):
                    for dy in(-1,0,1):
                        n=(cx+dx,cy+dy)
                        if 0<=n[0]<W and 0<=n[1]<H and n not in seen and a[n][3] and hx(a[n]) in SHIRT: seen.add(n); q.append(n)
            if len(comp)>=min_size: comps.append(comp)
    # 얼굴 음영 제외: 피부색 가장 큰 덩어리(얼굴)의 범위 안에 중심이 있는 덩어리는 옷이 아니다
    face=_face_box(im)
    for comp in comps:
        cx=sum(p[0] for p in comp)/len(comp); cy=sum(p[1] for p in comp)/len(comp)
        if face and face[0]-1<=cx<=face[2]+1 and face[1]-2<=cy<=face[3]: continue
        keep.update(comp)
    return keep
SKIN='faba8e'
def _face_box(im):
    a=im.load(); W,H=im.size; seen=set(); best=[]
    for y in range(H):
        for x in range(W):
            if (x,y) in seen or not a[x,y][3] or hx(a[x,y])!=SKIN: continue
            q=deque([(x,y)]); seen.add((x,y)); comp=[]
            while q:
                cx,cy=q.popleft(); comp.append((cx,cy))
                for dx in(-1,0,1):
                    for dy in(-1,0,1):
                        n=(cx+dx,cy+dy)
                        if 0<=n[0]<W and 0<=n[1]<H and n not in seen and a[n][3] and hx(a[n])==SKIN: seen.add(n); q.append(n)
            if len(comp)>len(best): best=comp
    if len(best)<15: return None
    xs=[p[0] for p in best]; ys=[p[1] for p in best]
    return (min(xs),min(ys),max(xs),max(ys))
def tint(im,cols,mask=None):
    if cols is None: return im.copy()
    out=im.copy(); a=out.load(); mask=mask if mask is not None else shirt_mask(im)
    m={s:rgb(c) for s,c in zip(SHIRT,cols)}
    for p in mask: a[p]=m[hx(a[p])]
    return out

# ---- 허리끈: 옷 색의 보색 (2026-12-04)
import colorsys
OUTLINE={'000000','020000','030101','080404','1b0e0e','251514'}
def belt_mask(im,shirt,reach=4):
    a=im.load(); W,H=im.size; out=set()
    for (x,y) in [(x,y) for y in range(H) for x in range(W)]:
        c=a[x,y]
        if not c[3] or (x,y) in shirt: continue
        h=hx(c)
        if h in OUTLINE or h in SHIRT or h==SKIN: continue
        up=any((x,y-k) in shirt for k in range(1,reach+1))
        dn=any((x,y+k) in shirt for k in range(1,reach+1))
        if up and dn: out.add((x,y))
    # 허리끈만: 옷의 아래쪽 2/3에서 후보가 가장 많은 줄 ±1줄
    if not out or not shirt: return set()
    ys=[y for _,y in shirt]; top,bot=min(ys),max(ys); lim=top+(bot-top)*0.35
    from collections import Counter
    cnt=Counter(y for _,y in out if y>=lim)
    if not cnt: return set()
    py,n=max(cnt.items(),key=lambda kv:(kv[1],kv[0]))
    if n<3: return set()
    return {(x,y) for x,y in out if abs(y-py)<=1}
def comp_colors(cols,base=None):
    main=rgb(cols[1] if cols else SHIRT[1])[:3]
    h,l,s=colorsys.rgb_to_hls(*[v/255 for v in main])
    h=(h+0.5)%1; s=max(s,0.45)
    res=[]
    for L in (0.52,0.38,0.26):
        r,g,b=colorsys.hls_to_rgb(h,L,s); res.append((int(r*255),int(g*255),int(b*255),255))
    return res
BELT={'늑대 가죽 갑옷':['3a3640','26232c','16141a'],
      '변이 짐승 가죽 갑옷':['3a3640','26232c','16141a'],
      '성수 가죽 갑옷':['f0d070','c89a38','8a6420']}   # 금색 허리끈   # 앞 네 단계는 원래 허리끈 그대로
def belt_for(cols):
    for n,c in TIERS:
        if c==cols: return BELT.get(n)
def tint_full(im,cols):
    m=shirt_mask(im); out=tint(im,cols,m); bm=belt_mask(im,m)
    bcols=belt_for(cols)
    if not bm or not bcols: return out
    a=out.load(); src=im.load()
    shades=sorted({hx(src[p]) for p in bm}, key=lambda h: -sum(rgb(h)[:3]))
    bc=[rgb(c) for c in bcols]
    mp={h:bc[min(i*len(bc)//max(1,len(shades)),len(bc)-1)] for i,h in enumerate(shades)}
    for p in bm: a[p]=mp[hx(src[p])]
    return out

# ---- 바지: 늑대 가죽부터 검은 계열 (2026-12-04)
PANTS={'늑대 가죽 갑옷':['4e4a56','3a3742','2a2832','1c1a22','121016'],
       '변이 짐승 가죽 갑옷':['4e4a56','3a3742','2a2832','1c1a22','121016'],
       '성수 가죽 갑옷':['4e4a56','3a3742','2a2832','1c1a22','121016']}
BROWN={'905f4b','6c4234','563a33','4a2e27','432925','37221f','251514'}
def pants_mask(im,shirt,belt):
    a=im.load(); W,H=im.size
    if not shirt: return set()
    ys=sorted(y for _,y in shirt); sc=sum(ys)/len(ys)
    face=_face_box(im)
    xs=[x for x,_ in shirt]; x0,x1=min(xs)-4,max(xs)+4
    sx=[x for x,_ in shirt]; sw=max(sx)-min(sx); sh=max(ys)-min(ys)
    if face and sw>sh*1.4:   # 엎드린 프레임: 다리가 얼굴 반대쪽 옆으로 뻗어 있다
        fcx=(face[0]+face[2])/2; scx=sum(sx)/len(sx); y0,y1=min(ys)-2,max(ys)+8
        xr=range(0,min(sx)+3) if fcx>scx else range(max(sx)-3,W)
        return {(x,y) for y in range(max(0,y0),min(H,y1)) for x in xr if a[x,y][3] and hx(a[x,y]) in BROWN and (x,y) not in shirt}
    if face and (face[1]+face[3])/2 > sc:   # 거꾸로 선 프레임(공중제비 등): 다리가 위에 있다
        cut=min(y for _,y in belt) if belt else ys[int(len(ys)*0.25)]
        cut=min(cut,face[1]-6)
        rng=range(0,cut)
    else:
        cut=max(y for _,y in belt) if belt else ys[int(len(ys)*0.75)]
        if face: cut=max(cut,face[3]+4)
        rng=range(cut+1,H)
    return {(x,y) for y in rng for x in range(max(0,x0),min(W,x1+1)) if a[x,y][3] and hx(a[x,y]) in BROWN and (x,y) not in shirt}
def tint_all(im,cols):
    name=next((n for n,c in TIERS if c==cols),None)
    m=shirt_mask(im); bm=belt_mask(im,m); out=tint_full(im,cols)
    pc=PANTS.get(name)
    if not pc: return out
    pm=pants_mask(im,m,bm)
    a=out.load(); src=im.load()
    order=sorted(BROWN,key=lambda h:-sum(rgb(h)[:3]))
    mp={h:rgb(pc[min(i*len(pc)//len(order),len(pc)-1)]) for i,h in enumerate(order)}
    for p in pm:
        if p in bm: continue
        a[p]=mp[hx(src[p])]
    return out

# ---- 성수 가죽 갑옷: 금실로 꿰맨 자리 (옷 가장자리 안쪽 한 줄 중 어두운 음영 픽셀)
GOLD_TIER=None  # 금실 꿰맨 자리는 쓰지 않음 (허리끈만 금색)
GOLD=['e8c45a','b88a2e']
def tint_final(im,cols):
    out=tint_all(im,cols)
    name=next((n for n,c in TIERS if c==cols),None)
    if name!=GOLD_TIER: return out
    m=shirt_mask(im); bm=belt_mask(im,m)
    a=out.load(); src=im.load(); W,H=im.size
    for (x,y) in m:
        if (x,y) in bm: continue
        if hx(src[x,y])!=SHIRT[2]: continue      # 원래 옷의 어두운 주름·솔기 자리만
        n=sum(1 for dx,dy in((1,0),(-1,0),(0,1),(0,-1)) if (x+dx,y+dy) in m and hx(src[x+dx,y+dy])==SHIRT[2])
        if n<=1: a[x,y]=rgb(GOLD[0] if (x+y)%2 else GOLD[1])   # 가는 선(솔기)만 금실로
    return out
