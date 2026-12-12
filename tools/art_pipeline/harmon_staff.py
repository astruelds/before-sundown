# 하몬 지팡이 공통: 바닥에 누운 지팡이 (사용자 그림 기준)
from PIL import Image
OUT=(27,14,14,255); W1=(144,95,75,255); D=(86,58,51,255); M=(108,66,52,255)
def ground_staff(img,x0,y,flip=False):
    """x0=왼쪽 끝, y=아래 외곽선 줄. 동쪽 기준: 왼쪽이 가는 끝, 오른쪽이 두꺼운 손잡이. flip=True면 좌우 반대"""
    px=img.load(); N=30; TH=13
    def put(i,yy,c):
        x=x0+(N-1-i if flip else i)
        if 0<=x<img.width and 0<=yy<img.height: px[x,yy]=c
    for i in range(N):
        put(i,y,OUT); put(i,y-1,W1 if i%9 else D)
        if i<TH: put(i,y-2,OUT)
        else: put(i,y-2,D if i<N-3 else M); put(i,y-3,OUT)
    put(-1,y-1,OUT); put(N,y-1,OUT); put(N,y-2,OUT)
if __name__=='__main__':
    import sys
    for name,fl in (('east',False),('west',True)):
        im=Image.new('RGBA',(34,6),(0,0,0,0)); ground_staff(im,2,4,fl); im.save(f'{sys.argv[1]}/harmon_staff_ground_{name}.png')
