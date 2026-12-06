# 발리 다쳐서 물러나기 (작은 발리 0.585배, 2026-12-05): 움찔 거꾸로 앞 3프레임 → 걷기 거꾸로 1.5바퀴(1.75px/프레임) → 걷기 0번 0.5초
from PIL import Image
import glob, os
os.chdir('/home/claude/fantasy/assets/characters_pixellab/barley')
A='pixellab/Idle/animations/'
def L(n): return [Image.open(f).convert('RGBA') for f in sorted(glob.glob(A+n+'/east/*.png'))]
fl=L('flinching_and_stepping_back_ears_flat_tail_tucked')[::-1]; walk=L('Walking')
frames=[];durs=[]; x=90.0
def add(im,ms):
    S=Image.new('RGBA',(150,56),(96,122,72,255)); S.alpha_composite(im,(round(x),0)); frames.append(S.resize((600,224),Image.NEAREST)); durs.append(ms)
for im,ms in zip(fl[:3],(160,80,80)): add(im,ms)
for k in range(int(len(walk)*1.5)): x-=1.75; add(walk[len(walk)-1-(k%len(walk))],95)
add(walk[0],500)
frames[0].save('barley_hurt_back.gif',save_all=True,append_images=frames[1:],duration=durs,loop=0,disposal=2)
