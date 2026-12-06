from PIL import Image, ImageSequence
from collections import deque
import sys, json
pal=[tuple(int(h[k:k+2],16) for k in (1,3,5)) for h in (l.strip() for l in open('/home/claude/assets_in/c01v2/teo_original_palette.hex')) if h]
def nearest(c): return min(pal,key=lambda p:(p[0]-c[0])**2*0.3+(p[1]-c[1])**2*0.59+(p[2]-c[2])**2*0.11)
def keep_main(im, min_keep=40):
    W,H=im.size; a=im.load(); seen=set(); comps=[]
    for y in range(H):
        for x in range(W):
            if a[x,y][3] and (x,y) not in seen:
                q=deque([(x,y)]); seen.add((x,y)); comp=[]
                while q:
                    cx,cy=q.popleft(); comp.append((cx,cy))
                    for dx in (-1,0,1):
                        for dy in (-1,0,1):
                            nx,ny=cx+dx,cy+dy
                            if 0<=nx<W and 0<=ny<H and (nx,ny) not in seen and a[nx,ny][3]: seen.add((nx,ny)); q.append((nx,ny))
                comps.append(comp)
    comps.sort(key=len,reverse=True); removed=0
    for comp in comps[1:]:
        if len(comp)<min_keep or True:
            for p in comp: a[p]=(0,0,0,0)
            removed+=len(comp)
    return removed
def clean_frame(fr, remove_islands=True, extra_mask=None):
    im=fr.convert('RGBA'); px=im.load(); changed=0
    rem=keep_main(im) if remove_islands else 0
    for y in range(im.height):
        for x in range(im.width):
            r,g,b,al=px[x,y]
            if al:
                n=nearest((r,g,b))
                if n!=(r,g,b): changed+=1
                px[x,y]=n+(255,)
    return im,rem,changed
