import math, json, sys
from PIL import Image, ImageDraw, ImageOps
from collections import deque
SKIN=(0xfa,0xba,0x8e)
def comps(im,col):
    a=im.load();w,h=im.size;seen=set();out=[]
    for y in range(h):
        for x in range(w):
            if (x,y) in seen or a[x,y][3]==0 or a[x,y][:3]!=col: continue
            q=deque([(x,y)]);seen.add((x,y));c=[]
            while q:
                cx,cy=q.popleft();c.append((cx,cy))
                for dx in (-1,0,1):
                    for dy in (-1,0,1):
                        n=(cx+dx,cy+dy)
                        if 0<=n[0]<w and 0<=n[1]<h and n not in seen and a[n][3] and a[n][:3]==col: seen.add(n);q.append(n)
            out.append(c)
    return out
def find_hand(im):
    a=im.load(); pts=[(x,y) for x in range(im.width) for y in range(im.height) if a[x,y][3]]
    b=im.getbbox(); cx=sum(p[0] for p in pts)/len(pts); top=b[1]
    shoulder=(cx, top+30)
    cs=[c for c in comps(im,SKIN) if len(c)>=3]
    if not cs: return None
    face=max(cs,key=lambda c: len(c) if min(p[1] for p in c)<top+26 else 0)
    cand=[c for c in cs if c is not face and sum(p[1] for p in c)/len(c)>top+22]
    if not cand: return None
    def cen(c): return (sum(p[0] for p in c)/len(c), sum(p[1] for p in c)/len(c))
    best=max(cand,key=lambda c: math.dist(cen(c),shoulder))
    hx,hy=cen(best); ang=math.degrees(math.atan2(hy-shoulder[1],hx-shoulder[0]))
    return (round(hx,1),round(hy,1),round(ang,1),shoulder)
def sword():
    s=Image.new('RGBA',(9,34)); d=ImageDraw.Draw(s)
    d.rectangle((3,0,5,22),fill=(0x20,0x18,0x18,255)); d.rectangle((4,1,4,21),fill=(0xd8,0xdc,0xe0,255))
    d.rectangle((0,23,8,24),fill=(0x6c,0x42,0x34,255)); d.rectangle((3,25,5,31),fill=(0x43,0x29,0x25,255)); d.rectangle((3,32,5,33),fill=(0x90,0x5f,0x4b,255))
    return s,(4,28)   # pivot at grip
def attach(im,hand,behind=False):
    s,(px,py)=sword(); hx,hy,ang,_=hand
    rot=-(ang+90)  # sword drawn pointing up (-90deg); rotate to arm direction
    big=Image.new('RGBA',(80,80)); big.paste(s,(40-px,40-py)); r=big.rotate(rot,resample=Image.NEAREST,center=(40,40))
    out=Image.new('RGBA',im.size)
    if behind: out.alpha_composite(r,(int(hx)-40,int(hy)-40)); out.alpha_composite(im)
    else: out.alpha_composite(im); out.alpha_composite(r,(int(hx)-40,int(hy)-40))
    return out

FACING={'right':0,'down_right':45,'down':90,'up_right':-45,'up':-90,'left':180,'down_left':135,'up_left':-135}
def hand_cands(im):
    a=im.load(); b=im.getbbox(); top=b[1]
    cs=[c for c in comps(im,SKIN) if len(c)>=3]
    if not cs: return []
    face=max(cs,key=lambda c: len(c) if min(p[1] for p in c)<top+26 else 0)
    return [(sum(p[0] for p in c)/len(c), sum(p[1] for p in c)/len(c)) for c in cs if c is not face and sum(p[1] for p in c)/len(c)>top+22]
def track(frames,direction):
    """pick the striking hand: candidate farthest along facing at peak, then follow nearest."""
    fa=math.radians(FACING[direction]); fx,fy=math.cos(fa),math.sin(fa)
    C=[hand_cands(f) for f in frames]
    score=[(max((c[0]*fx+c[1]*fy for c in cs),default=-1e9),i) for i,cs in enumerate(C)]
    peak=max(score)[1]; pk=max(C[peak],key=lambda c:c[0]*fx+c[1]*fy)
    out=[None]*len(frames); out[peak]=pk
    for rng in (range(peak+1,len(frames)),range(peak-1,-1,-1)):
        prev=pk
        for i in rng:
            if C[i]:
                c=min(C[i],key=lambda c:math.dist(c,prev))
                out[i]=c; prev=c; continue
            out[i]=prev
    return [(round(x,1),round(y,1),FACING[direction]) for x,y in out], peak
