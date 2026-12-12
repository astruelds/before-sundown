# 가방 버튼 아이콘 4단계 (2026-12-07): 낡은 가방 → 가죽 배낭 → 여행 배낭 → 원정 배낭
#  사용자가 고른 그림(화면 캡처 2배)을 1배로 되돌려 원래 팔레트 색으로 맞추고, 바탕(캡처 배경)은 투명으로
import sys, glob
import numpy as np
from PIL import Image
SRCDIR,OUT=sys.argv[1],sys.argv[2]
pal=set()
for f in glob.glob(f'{SRCDIR}/*.png'):
    a=np.asarray(Image.open(f).convert('RGBA')).reshape(-1,4); pal|={tuple(int(v) for v in c[:3]) for c in a if c[3]>200}
pal=np.array(sorted(pal),dtype=int)
def from_capture(path):
    a=np.asarray(Image.open(path).convert('RGB')).astype(int)
    best=None
    for px in (0,1):
        for py in (0,1):
            s=a[py:,px:]; H=(s.shape[0]//2)*2; W=(s.shape[1]//2)*2; s=s[:H,:W]
            e=np.abs(s[0::2,0::2]-s[1::2,1::2]).sum()
            if best is None or e<best[0]: best=(e,px,py)
    sm=a[best[2]::2,best[1]::2]
    bgc=np.array([17,17,17]); bg=np.abs(sm-bgc).sum(-1)<8
    d=((sm[...,None,:]-pal[None,None])**2).sum(-1); snap=pal[d.argmin(-1)]
    out=np.zeros(sm.shape[:2]+(4,),np.uint8); out[...,:3]=snap; out[...,3]=np.where(bg,0,255)
    im=Image.fromarray(out,'RGBA'); return im.crop(im.getbbox())
def satchel_from_frame(path,inset=4):
    im=Image.open(path).convert('RGBA'); bb=im.getbbox(); im=im.crop((bb[0]+inset,bb[1]+inset,bb[2]-inset,bb[3]-inset))
    a=np.asarray(im).copy(); gray=(np.abs(a[...,:3]-[0x2e,0x2a,0x2b]).sum(-1)<6)|(np.abs(a[...,:3]-[0x4a,0x46,0x48]).sum(-1)<6)
    a[gray]=0; im=Image.fromarray(a,'RGBA'); return im.crop(im.getbbox())
caps=sys.argv[3:7]
icons=[satchel_from_frame(f'{SRCDIR}/rkqkd1.png')]+[from_capture(c) for c in caps[1:]]
def keep_main(im):
    # 가장 큰 덩어리(가방)만 남김: 액자 모서리 점·캡처에 남은 테두리 선 제거
    a=np.asarray(im).copy(); op=a[...,3]>0; h,w=op.shape; lab=np.zeros((h,w),int); n=0; sizes={}
    for y in range(h):
        for x in range(w):
            if op[y,x] and not lab[y,x]:
                n+=1; st=[(y,x)]; lab[y,x]=n; c=0
                while st:
                    yy,xx=st.pop(); c+=1
                    for dy in(-1,0,1):
                        for dx in(-1,0,1):
                            v,u=yy+dy,xx+dx
                            if 0<=v<h and 0<=u<w and op[v,u] and not lab[v,u]: lab[v,u]=n; st.append((v,u))
                sizes[n]=c
    main=max(sizes,key=sizes.get); a[lab!=main]=0
    out=Image.fromarray(a,'RGBA'); return out.crop(out.getbbox())
icons=[keep_main(i) for i in icons]
names=['bag_old','bag_leather','bag_travel','bag_explorer']
for n,ic in zip(names,icons): ic.save(f'{OUT}/icon_{n}.png'); print(n,ic.size)
