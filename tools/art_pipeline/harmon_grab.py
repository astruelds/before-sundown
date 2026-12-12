# 망자 하몬 '두 팔 들고 앉으며 잡기' (동쪽) : 빨간 눈 덧칠 + 프레임 순서/멈춤
import sys
from PIL import Image
src=sys.argv[1]; out=sys.argv[2]
R=(236,40,32,255); L=(255,150,120,255); D=(140,20,20,255)
EYE={0:[(47,28),(48,28),(47,29)],1:[(46,28),(47,28),(46,29)],2:[(44,28),(45,28),(44,29)],
     5:[(50,36),(51,36),(52,36)],6:[(53,37),(54,37),(53,38)],7:[(52,35),(53,35),(52,36)],8:[(49,32),(50,32),(49,33)]}
im=Image.open(src); F=[]
for i in range(im.n_frames):
    im.seek(i); f=im.convert('RGBA'); px=f.load()
    if i in EYE:
        for k,(x,y) in enumerate(EYE[i]): px[x,y]=L if k==0 else R
    else:  # 3,4: PixelLab 노란 눈 -> 빨강
        for y in range(84):
            for x in range(84):
                r,g,b,a=px[x,y]
                if a and y<40 and r>g>b and r-b>60: px[x,y]=L if (r,g,b)==(224,192,112) and (x+y)%3==0 else (R if r>200 else D)
    F.append(f)
for i,f in enumerate(F): f.save(out.replace('.gif',f'_{i}.png'))
seq=[(0,200),(1,150),(2,110),(3,110),(4,450),(5,70),(6,70),(7,400),(8,160),(1,200)]  # 4=예고 멈춤, 5·6=잡기 판정, 7=잡은 채 멈춤(빈틈)
fr=[F[i].resize((336,336),Image.NEAREST) for i,_ in seq]
bg=[Image.new('RGBA',(336,336),(60,72,52,255)) for _ in fr]
for b,f in zip(bg,fr): b.alpha_composite(f)
bg[0].convert('RGB').save(out,save_all=True,append_images=[b.convert('RGB') for b in bg[1:]],duration=[d for _,d in seq],loop=0)
