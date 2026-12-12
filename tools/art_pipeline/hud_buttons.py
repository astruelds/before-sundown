# 오른쪽 위 가방·톱니바퀴 버튼 (2026-12-07). PixelLab 후보 중 테두리 하나 + 아이콘만 따로 골라 짝을 맞춤
#  보통 테두리 = rkqkd1의 갈색 테두리, 마우스 올림 = rkqkd4의 금색 테두리, 아이콘 = 가방 rkqkd6, 톱니 xhqsl7
import sys, os
from PIL import Image
SRC,OUT=sys.argv[1],sys.argv[2]; os.makedirs(OUT,exist_ok=True)
NAVY=(20,24,44,102)   # 버튼 안쪽 바탕만 진하기 40% (알파 102) (테두리·아이콘은 불투명, 2026-12-07)
GRAY={(0x2e,0x2a,0x2b),(0x4a,0x46,0x48)}
ld=lambda n: Image.open(f'{SRC}/{n}.png').convert('RGBA')
def frame_only(n):
    im=ld(n); p=im.load(); w,h=im.size; bb=im.getbbox(); y=(bb[1]+bb[3])//2
    t=bb[0]
    while t<w and p[t,y][:3] not in GRAY: t+=1          # 왼쪽 테두리 두께 (안쪽 회색까지)
    inset=t-bb[0]
    for yy in range(bb[1]+inset,bb[3]-inset):
        for xx in range(bb[0]+inset,bb[2]-inset): p[xx,yy]=NAVY
    for yy in range(h):
        for xx in range(w):
            if p[xx,yy][3] and p[xx,yy][:3] in GRAY: p[xx,yy]=NAVY
    return im.crop(bb), inset
def icon_only(n):
    im=ld(n); return im.crop(im.getbbox())
fn,ins=frame_only('rkqkd1'); fh,ins2=frame_only('rkqkd4')
# 두 테두리 크기를 같게 (작은 쪽 기준 가운데 맞춤)
W=max(fn.width,fh.width); H=max(fn.height,fh.height)
def pad(im):
    c=Image.new('RGBA',(W,H),(0,0,0,0)); c.alpha_composite(im,((W-im.width)//2,(H-im.height)//2)); return c
fn,fh=pad(fn),pad(fh); fn.save(f'{OUT}/btn_frame_normal.png'); fh.save(f'{OUT}/btn_frame_hover.png')
icons={'bag':icon_only('rkqkd6'),'gear':icon_only('xhqsl7')}
inner=W-2*max(ins,ins2)-2
for k,ic in icons.items():
    if max(ic.size)>inner:   # 칸보다 크면 원본 비율 그대로 한 칸 작게 (정수 배율 유지 위해 잘라내지 않고 그대로 두되 경고)
        print('icon bigger than inner',k,ic.size,inner)
    ic.save(f'{OUT}/icon_{k}.png')
    for st,fr in (('normal',fn),('hover',fh)):
        b=fr.copy(); b.alpha_composite(ic,((W-ic.width)//2,(H-ic.height)//2)); b.save(f'{OUT}/btn_{k}_{st}.png')
print('frame',W,H,'inset',ins,ins2,{k:v.size for k,v in icons.items()})
