"""캐릭터 몸에서 가장 넓은 부분(정면 그림 기준)으로 발밑 그림자 크기를 정한다. 2026-12-05
그림자 = 가로: 가장 넓은 폭 x 0.9 (2px 단위), 세로: 가로의 1/3 (2px 단위), 배경 도트(2px)에 맞춰 반 크기로 그린 뒤 2배."""
import numpy as np
from PIL import Image, ImageDraw
def widest(img):
    a=np.asarray(img.convert('RGBA'))[...,3]>0
    w=0
    for row in a:
        xs=np.where(row)[0]
        if len(xs): w=max(w,xs.max()-xs.min()+1)
    return w
def shadow_for(img,scale=0.9,alpha=130):
    w=widest(img); W=max(8,int(round(w*scale/2))*2); H=max(4,int(round(W/3/2))*2)
    s=Image.new('RGBA',(W//2,H//2),(0,0,0,0)); ImageDraw.Draw(s).ellipse([0,0,W//2-1,H//2-1],fill=(24,18,10,alpha))
    return s.resize((W,H),Image.NEAREST),w
