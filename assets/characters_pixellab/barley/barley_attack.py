# 발리 공격 (작은 발리 0.585배, 2026-12-05): 공격준비 → 달리기 → 짖기(입에 충격표시) 1번 → 원래 자리로 뒷걸음. 전체 2배속.
from PIL import Image, ImageDraw
import glob, math, os
os.chdir('/home/claude/fantasy/assets/characters_pixellab/barley')
K=0.585
A='pixellab/Idle/animations/'
def clean(im):
    a=im.load(); w,h=im.size; seen=set()
    for y in range(h):
        for x in range(w):
            if a[x,y][3] and (x,y) not in seen:
                st=[(x,y)];comp=[];seen.add((x,y))
                while st:
                    p=st.pop();comp.append(p)
                    for d in((1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,-1),(1,-1),(-1,1)):
                        q=(p[0]+d[0],p[1]+d[1])
                        if 0<=q[0]<w and 0<=q[1]<h and q not in seen and a[q][3]: seen.add(q);st.append(q)
                if len(comp)<5:
                    for p in comp: a[p]=(0,0,0,0)
    return im
def L(n): return [clean(Image.open(f).convert('RGBA')) for f in sorted(glob.glob(A+n+'/east/*.png'))]
ready=L('attack_ready'); run=L('Running'); walk=L('Walking'); bark=L('bark_low')
def burst(r, rot=0):
    n=10; pts=[]
    for i in range(n*2):
        rr = r if i%2==0 else r*0.55
        t = math.pi*i/n + rot
        pts.append((rr*math.cos(t), rr*math.sin(t)))
    S=int(r*2+6); im=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(im); c=S/2
    def poly(s,col): d.polygon([(c+x*s,c+y*s) for x,y in pts],fill=col)
    poly(1.0,(40,24,16,255)); poly(0.84,(232,96,32,255)); poly(0.64,(255,206,60,255)); poly(0.38,(255,250,225,255))
    return im
# 입 위치(프레임 좌표, 중심) 와 반지름: 입이 완전히 가려지도록 입 중심에 맞춤
MOUTH={k:(round(x*K),round(y*K),round(r*K)) for k,(x,y,r) in {1:(70,25,12),2:(70,25,16),3:(73,30,16),4:(73,35,12)}.items()}
fx=[]
for k,f in enumerate(bark):
    big=Image.new('RGBA',(round(120*K),round(88*K)),(0,0,0,0)); big.alpha_composite(f,(0,0))
    if k in MOUTH:
        mx,my,r=MOUTH[k]; b=burst(r,0.16*(k%2)); big.alpha_composite(b,(mx-b.width//2,my-b.height//2))
    fx.append(big)
os.makedirs('fx_bark',exist_ok=True)
for k,(mx,my,r) in MOUTH.items(): burst(r,0.16*(k%2)).save(f'fx_bark/impact_{k}.png')
for k,f in enumerate(fx): f.save(f'fx_bark/bark_east_fx_{k}.png')
frames=[];durs=[]; X0=10; x=X0; tx=146
def add(im,ms):
    S=Image.new('RGBA',(200,56),(96,122,72,255)); ImageDraw.Draw(S).rectangle([tx,14,tx+8,50],fill=(60,60,70,255)); S.alpha_composite(im,(round(x),0)); frames.append(S.resize((800,224),Image.NEAREST)); durs.append(max(20,ms//2))
for k in range(len(ready)): add(ready[k],90)
i=0
while x<tx-42: x+=3.5; add(run[i%len(run)],70); i+=1
for f in fx: add(f,90)
k=0
while x>X0: x=max(X0,x-1.75); add(walk[len(walk)-1-(k%len(walk))],95); k+=1
add(ready[0],1200)
frames[0].save('barley_attack.gif',save_all=True,append_images=frames[1:],duration=durs,loop=0,disposal=2)
S=Image.new('RGBA',(round(120*K)*5,round(88*K)),(96,122,72,255))
for i,f in enumerate(fx[:5]): S.alpha_composite(f,(i*round(120*K),0))
S.resize((S.width*5,S.height*5),Image.NEAREST).save('/tmp/fx.png')
