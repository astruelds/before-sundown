"""3타를 두 번 치게: 처음부터 맞는 두 장까지 → 휘두르기 직전 3장부터 다시 → 맞는 두 장 → 나머지. (사용자 2026-12-08: 모든 3타는 2번)"""
import glob,json,os,shutil,sys
from PIL import Image
SET,A=sys.argv[1],sys.argv[2]; BK=int(sys.argv[3]) if len(sys.argv)>3 else 3
HJ=json.load(open(SET+'/hit_frames.json'))
bak=f'/home/claude/gs/bak_{os.path.basename(os.path.dirname(SET))}_{A}'
if not os.path.exists(bak): shutil.copytree(f'{SET}/{A}',bak)
multi={}
for d,h in HJ['hit'][A].items():
    fs=sorted(glob.glob(f'{bak}/{d}/*.png')); n=len(fs)
    s=max(h-BK,1)
    order=list(range(0,h+2))+list(range(s,h+2))+list(range(h+2,n))
    out=f'{SET}/{A}/{d}'
    for f in glob.glob(out+'/*.png'): os.remove(f)
    for i,k in enumerate(order): shutil.copy(fs[k],f'{out}/{i:02d}.png')
    h2=h+2+(h-s); multi[d]={'hits':[h,h2],'n':len(order)}
HJ.setdefault('multi',{})[A]=multi
HJ['multi']['note_ko']='3타 두 번 치기: hits = 맞는 장(두 장 중 첫 장) 두 곳. 피해는 한 번에 ×0.8씩 (2026-12-08)'
L=HJ.get('lunge',{}).get(A)
if L:   # 첫 타 전까지 나가고, 두 번째 타 뒤에 돌아옴
    PK=max(max(v) for v in L.values()); 
    for d,m in multi.items():
        h,h2=m['hits']; s=max(h-3,1); o=[]
        for i in range(m['n']):
            if i<s: o.append(0)
            elif i<=h: o.append(round(PK*(i-s+1)/(h-s+1)))
            elif i<=h2+1: o.append(PK)
        R=max(m['n']-(h2+2),3); o+=[round(PK*(1-k/R)) for k in range(1,R+1)]
        L[d]=o
json.dump(HJ,open(SET+'/hit_frames.json','w'),ensure_ascii=False,indent=1)
print({d:m['hits'] for d,m in multi.items()})
