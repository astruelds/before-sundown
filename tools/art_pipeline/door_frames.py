"""문 열림 2단계(반쯤, 다 열림) 자동 생성. 2026-12-04 규칙:
닫힘 -> 반쯤(문짝 5px 세로 띠) -> 다 열림(문짝 2px). 안쪽은 #1e1410 한 색. 돌·이끼 등 문이 아닌 픽셀은 건드리지 않는다."""
from PIL import Image
from collections import deque, Counter
import colorsys
DARK=(0x1e,0x14,0x10,255)
HALF=[(0x3a,0x22,0x16,255),(0x8a,0x58,0x38,255),(0x6a,0x3e,0x28,255),(0x5a,0x34,0x22,255),(0x4a,0x2a,0x1c,255)]
FULL=[(0x6a,0x3e,0x28,255),(0x4a,0x2a,0x1c,255)]
def lum(c): return 0.3*c[0]+0.59*c[1]+0.11*c[2]
def sat(c): return colorsys.rgb_to_hls(*[v/255 for v in c[:3]])[2]
def is_wood(c): return c[3] and 38<lum(c)<170 and sat(c)>0.2 and c[0]>=c[1]>=c[2]-4
def find_door(im,seed=None,box=None):
    a=im.load(); W,H=im.size
    cand=[]; seen=set()
    ys=range(int(H*0.5),H) if box is None else range(box[1],box[3])
    xs=range(0,W) if box is None else range(box[0],box[2])
    for y in ys:
        for x in xs:
            if (x,y) in seen or not is_wood(a[x,y]): continue
            q=deque([(x,y)]); seen.add((x,y)); comp=[]
            while q:
                cx,cy=q.popleft(); comp.append((cx,cy))
                for dx,dy in((1,0),(-1,0),(0,1),(0,-1)):
                    n=(cx+dx,cy+dy)
                    if n[0] in xs and n[1] in ys and n not in seen and is_wood(a[n]): seen.add(n); q.append(n)
            cand.append(comp)
    if seed: cand=[c for c in cand if seed in c] or cand
    def score(c):
        xs=[p[0] for p in c]; ys=[p[1] for p in c]; w=max(xs)-min(xs)+1; h=max(ys)-min(ys)+1
        if w<6 or h<10 or h<w*0.9: return -1
        fill=len(c)/(w*h)
        return len(c)*fill*(1+max(ys)/H)
    best=max(cand,key=score) if cand else None
    return best if best and score(best)>0 else None
def door_rows(comp):
    rows={}
    for x,y in comp: rows.setdefault(y,[]).append(x)
    return {y:(min(r),max(r)) for y,r in rows.items()}
def make(im,comp,double=False,grow=False):
    a=im.load(); rows=door_rows(comp)
    if grow:   # 양쪽 문: 씨앗 채우기가 놓친 바깥 문짝(경첩 때문에 끊긴 쪽)까지 나무를 따라 넓힌다
        def wd(c): return c[3] and sat(c)>=0.16 and lum(c)<125 and c[0]>c[2]+6
        for y,(x0,x1) in list(rows.items()):
            while x0-1>=0 and x0>min(v[0] for v in rows.values())-8 and (wd(a[x0-1,y]) or (c:=a[x0-1,y])[3] and c[2]>c[0]+6 and lum(c)<90 and wd(a[x0-2,y])): x0-=1
            while x1+1<im.size[0] and (wd(a[x1+1,y]) or (c:=a[x1+1,y])[3] and c[2]>c[0]+6 and lum(c)<90 and wd(a[x1+2,y])): x1+=1
            rows[y]=(x0,x1)
    X0=Counter(v[0] for v in rows.values()).most_common(1)[0][0]
    X1=Counter(v[1] for v in rows.values()).most_common(1)[0][0]
    outs=[]
    W=im.size[0]
    def blu(c): return c[3] and c[2]>c[0]+6
    # 경첩이 문 가장자리에 걸친 줄은 나무가 안쪽에서 시작한다 -> 위아래 2줄의 폭으로 넓힌다
    base=dict(rows)
    for y in base:
        near=[base[yy] for yy in range(y-2,y+3) if yy in base]
        rows[y]=(min(v[0] for v in near),max(v[1] for v in near))
    def woodish(c): return c[3] and sat(c)>=0.16 and lum(c)<125 and c[0]>=c[1]
    def stone(c): return c[3] and sat(c)<0.16 and lum(c)>=90
    # 위쪽 아치 안에 남은 나무 줄 (문짝 윗부분)도 안쪽으로 본다
    ymin=min(rows); x0,x1=rows[ymin]
    for y in range(ymin-1,max(-1,ymin-8),-1):
        xs=[x for x in range(x0,x1+1) if woodish(a[x,y])]
        if not xs: break
        rows[y]=(min(xs),max(xs)); x0,x1=rows[y]
    for leaf in (HALF,FULL):
        op=im.copy(); o=op.load(); M=set()
        # 문 안쪽 영역 R. 돌처럼 보이는 픽셀 중 바깥 아치 돌과 이어진 것만 남기고,
        # 안쪽에 떨어져 있는 금속(경첩·문고리·고리)은 모두 어둠으로 바꾼다 (2026-12-04)
        R={(x,y) for y,(x0,x1) in rows.items() for x in range(x0,x1+1)}
        def stoneish(c): return c[3] and (stone(c) or c[2]>c[0]+6 or c[1]>c[0])
        keep=set(); q=deque()
        for (x,y) in R:
            if stoneish(a[x,y]) and any((x+dx,y+dy) not in R and 0<=x+dx<W and stoneish(a[x+dx,y+dy]) for dx,dy in((1,0),(-1,0),(0,1),(0,-1))):
                keep.add((x,y)); q.append((x,y))
        while q:
            x,y=q.popleft()
            for dx,dy in((1,0),(-1,0),(0,1),(0,-1)):
                n=(x+dx,y+dy)
                if n in R and n not in keep and stoneish(a[n]) and abs(n[0]-x)+abs(n[1]-y)==1:
                    # 바깥 돌에서 2px 넘게 파고든 것은 금속으로 본다
                    if min(abs(n[0]-rows[n[1]][0]),abs(n[0]-rows[n[1]][1]))<=1 or n[1]<=min(rows)+1:
                        keep.add(n); q.append(n)
        for (x,y) in list(keep):   # 가로로 3px 넘게 이어진 푸른 회색 = 경첩 (돌 그림자가 아니다)
            c=a[x,y]
            if not stone(c):
                nk=lambda q: q in keep and not stone(a[q])
                run=1; k=1
                while nk((x+k,y)): run+=1; k+=1
                k=1
                while nk((x-k,y)): run+=1; k+=1
                if run>=3: keep.discard((x,y))
        for (x,y) in R:
            if (x,y) in keep: continue
            o[x,y]=DARK; M.add((x,y))
        # 안쪽에 남은 점(경첩·고리·작은 나무 조각)을 지운다: 네 이웃 중 셋 이상이 어둠이면 어둠으로
        ys=[p[1] for p in M]; xs=[p[0] for p in M]
        for _ in range(6):
            add=[]
            for y in range(min(ys)-2,max(ys)+1):
                for x in range(min(xs)-1,max(xs)+2):
                    if (x,y) in M or not (0<=x<W and 0<=y<im.size[1]): continue
                    c=a[x,y]
                    if (x,y) in keep or stone(c) or lum(c)>=125: continue
                    k=sum((x+dx,y+dy) in M for dx,dy in((1,0),(-1,0),(0,1),(0,-1)))
                    if k>=3 or (k>=2 and woodish(c)): add.append((x,y))
            if not add: break
            for p in add: M.add(p); o[p]=DARK
        for y,(x0,x1) in rows.items():   # 문짝 띠 자리의 경첩 잔재도 문짝으로 덮는다 (양쪽 대칭)
            for i in range(len(leaf)):
                for x in ([X0+i]+([X1-i] if double else [])):
                    if (x,y) in R and not stone(a[x,y]): M.add((x,y)); o[x,y]=DARK
        for y,(x0,x1) in rows.items():
            for i,col in enumerate(leaf):
                x=X0+i
                if x0<=x<=x1 and (x,y) in M: o[x,y]=col
                if double:   # 양쪽 문: 오른쪽 문짝을 좌우 대칭으로
                    x=X1-i
                    if x0<=x<=x1 and (x,y) in M: o[x,y]=col
            # 문짝 띠 안쪽으로 튀어나온 경첩·금속은 잘라낸다 (돌만 남김)
            L=X0+len(leaf); Rr=(X1-len(leaf)) if double else x1
            for x in range(max(L,x0),Rr+1):
                if (x,y) in R and not stone(a[x,y]) and o[x,y]!=DARK:
                    o[x,y]=DARK; M.add((x,y))
            if double:   # 문틀 밖으로 튀어나온 경첩 끝: 반대쪽 문틀 픽셀을 거울로 가져와 좌우 대칭
                for x in list(range(x0-4,x0))+list(range(x1+1,x1+5)):
                    mx=X0+X1-x
                    if 0<=x<W and 0<=mx<W and blu(a[x,y]) and not stone(a[x,y]) and not blu(a[mx,y]):
                        o[x,y]=a[mx,y]
                for x in range(x0-3,x0):   # 왼쪽 문틀 테두리는 오른쪽을 거울로 (문 테두리 나무 띠 폭을 맞춘다)
                    mx=X0+X1-x
                    if 0<=x<W and 0<=mx<W and not (stone(a[x,y]) and stone(a[mx,y])): o[x,y]=o[mx,y]
        outs.append(op)
    return outs

def find_door_seed(im,seed,box):
    """돌 아치 안쪽을 씨앗에서부터 채운다: 회색 돌(채도 낮음)과 밝은 벽에서 멈춘다. 판자 사이 어두운 선은 포함."""
    a=im.load(); x0,y0,x1,y1=box
    def ok(c): return c[3] and lum(c)<175 and (sat(c)>=0.16 or lum(c)<48) and not (c[1]>c[0]+2 or c[2]>c[0]+6)
    seen={seed}; q=deque([seed]); comp=[]
    while q:
        x,y=q.popleft(); comp.append((x,y))
        for dx,dy in((1,0),(-1,0),(0,1),(0,-1)):
            n=(x+dx,y+dy)
            if x0<=n[0]<x1 and y0<=n[1]<y1 and n not in seen and ok(a[n]): seen.add(n); q.append(n)
    return comp
