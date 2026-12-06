import sys,glob
from PIL import Image, ImageOps
T='/home/claude/teo8/sprites/c01/teo'
def load(act,d):
    fs=sorted(glob.glob(f'{T}/{act}_{d}_[0-9]*.png'))
    if fs: return [Image.open(f).convert('RGBA') for f in fs]
    m={'left':'right','down_left':'down_right','up_left':'up_right'}[d]
    return [ImageOps.mirror(Image.open(f).convert('RGBA')) for f in sorted(glob.glob(f'{T}/{act}_{m}_[0-9]*.png'))]
def compass(act,path,dur=100,hold=0):
    pos={'up_left':(0,0),'up':(1,0),'up_right':(2,0),'left':(0,1),'right':(2,1),'down_left':(0,2),'down':(1,2),'down_right':(2,2)}
    R={d:load(act,d) for d in pos}; n=max(len(v) for v in R.values()); G=[]
    for t in range(n):
        S=Image.new('RGBA',(288,288),(90,110,70,255))
        for d,(x,y) in pos.items(): S.alpha_composite(R[d][min(t,len(R[d])-1)],(x*96,y*96))
        G.append(S.resize((576,576),Image.NEAREST))
    G[0].save(path,save_all=True,append_images=G[1:],duration=[dur]*(n-1)+[dur+hold],loop=0,disposal=2)
if __name__=='__main__': compass(sys.argv[1],sys.argv[2],int(sys.argv[3]) if len(sys.argv)>3 else 100,500)
