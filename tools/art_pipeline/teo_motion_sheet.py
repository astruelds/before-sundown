from PIL import Image, ImageDraw, ImageFont
import glob, os
F=ImageFont.truetype('/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc',16,index=1)
B='teo8/sprites/c01/teo'; V='teo8_v2_motions'
OLD=['right','down_right','down','up_right','up']; NEW=['east','south-east','south','north-east','north']; DK=['동','남동','남','북동','북']
def old(act): return [sorted(glob.glob(f'{B}/{act}_{d}_[0-9]*.png')) for d in OLD]
def new(act): return [sorted(glob.glob(f'{V}/{act}/{d}/*.png')) for d in NEW]
def climb():
    r=new('climb'); return r
SHEETS={
'teo_motions_1_move':[('대기',old('idle')),('전투 대기',old('idle_fight')),('걷기',old('walk')),('달리기',old('run')),('전력 질주',old('sprint')),('달리며 점프',old('jump_run')),('피하기',old('dodge')),('구르기',old('flip')),('웅크리기',new('crouch')),('오르기 (남·북 사다리, 동 밧줄)',new('climb')),('엎드리기',old('prone')),('기뻐 뛰기',old('jump_happy'))],
'teo_motions_2_fight':[('막기',old('block')),('왼손 찌르기',old('punch_left')),('오른손 찌르기',old('punch_right')),('연타',old('punch_combo')),('올려 베기',old('uppercut')),('높이 차기',old('kick_high')),('휩쓸기 발차기',old('kick_sweep')),('던지기',old('throw')),('크게 맞기',new('hurt_big')),('쓰러지기',old('fall')),('일어나기',old('get_up'))],
'teo_motions_3_life':[('줍기',old('pickup')),('땅 파기',old('dig')),('밀기',old('push')),('당기기',old('pull')),('마시기',old('drink')),('기도 (무릎 꿇고)',old('pray')),('주저앉아 기도',new('pray_sit')),('앉아 쉬기',new('sit')),('앉았다 일어나기',new('sit_getup')),('가리키며 말하기',new('point_talk')),('누워 자기',new('sleep'))],
}
LW=210; C=96; HDR=28; N=40
for name,rows in SHEETS.items():
    seqs=[[[Image.open(f).convert('RGBA') for f in fs] for fs in r] for _,r in rows]
    W=LW+5*C; H=HDR+len(rows)*C; frames=[]
    for t in range(N):
        S=Image.new('RGB',(W,H),(96,122,72)); d=ImageDraw.Draw(S)
        for j,k in enumerate(DK): d.text((LW+j*C+C//2-10,4),k,font=F,fill='white')
        for i,((lab,_),row) in enumerate(zip(rows,seqs)):
            y=HDR+i*C
            if i%2: d.rectangle([0,y,W,y+C-1],fill=(88,114,66))
            d.text((8,y+C//2-11),lab,font=F,fill='white')
            for j,fr in enumerate(row):
                if not fr: d.text((LW+j*C+C//2-5,y+C//2-11),'–',font=F,fill=(200,200,200)); continue
                im=fr[t%len(fr)]
                if im.size!=(96,96):
                    p=Image.new('RGBA',(96,96)); p.alpha_composite(im,((96-im.width)//2,(96-im.height)//2)); im=p
                S.paste(im,(LW+j*C,y),im)
        frames.append(S)
    frames[0].save(f'/home/claude/c01_review/{name}.gif',save_all=True,append_images=frames[1:],duration=110,loop=0)
    print(name,W,H)
