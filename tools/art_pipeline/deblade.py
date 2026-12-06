from PIL import Image
from collections import deque
W=(0xea,0xd0,0xaf)
DARK={(0,0,0),(2,0,0),(3,1,1),(8,4,4),(0x1b,0x0e,0x0e),(0x25,0x15,0x14)}
def comps(im,pred):
    a=im.load();w,h=im.size;seen=set();out=[]
    for y in range(h):
        for x in range(w):
            if (x,y) in seen or not pred(a[x,y]): continue
            q=deque([(x,y)]);seen.add((x,y));c=[]
            while q:
                cx,cy=q.popleft();c.append((cx,cy))
                for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    n=(cx+dx,cy+dy)
                    if 0<=n[0]<w and 0<=n[1]<h and n not in seen and pred(a[n]): seen.add(n);q.append(n)
            out.append(c)
    return out
def deblade(im,minsize=10):
    im=im.copy();a=im.load();w,h=im.size;removed=set()
    for c in comps(im,lambda p:p[3] and p[:3]==W):
        if len(c)>=minsize:
            for p in c: a[p]=(0,0,0,0); removed.add(p)
    for _ in range(3):
        kill=[]
        for y in range(h):
            for x in range(w):
                p=a[x,y]
                if not p[3] or p[:3] not in DARK: continue
                nb=[a[x+dx,y+dy] for dx,dy in ((1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,-1),(1,-1),(-1,1)) if 0<=x+dx<w and 0<=y+dy<h]
                near_removed=any((x+dx,y+dy) in removed for dx in (-1,0,1) for dy in (-1,0,1))
                body=sum(1 for q in nb if q[3] and q[:3] not in DARK)
                if near_removed and body==0: kill.append((x,y))
        for p in kill: a[p]=(0,0,0,0); removed.add(p)
    # drop small islands
    cs=comps(im,lambda p:p[3]); cs.sort(key=len,reverse=True)
    for c in cs[1:]:
        for p in c: a[p]=(0,0,0,0)
    return im,len(removed)
