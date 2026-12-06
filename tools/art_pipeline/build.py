import os, shutil, glob
from PIL import Image, ImageDraw, ImageFont
F='/home/claude/fantasy'; V=F+'/assets/backgrounds/v0.4'
O='/home/claude/review/before_sundown_assets'
shutil.rmtree('/home/claude/review',ignore_errors=True)
names={'01':'hasl_ground','02':'hasl_buildings','03':'hasl_damage_states','04':'common_props','05':'borders_fences',
'06':'nature_cliffs','07':'water_shore_bridge','08':'ch13_bog','09':'ch07_dark_forest','10':'riven_castle_city',
'11':'cave_mine_crypt','12_01':'hasl_ground_night','12_02':'hasl_buildings_night','12_03':'hasl_damage_states_night',
'13':'hasl_dirt_road_joins','14':'hasl_edge_blocks','15':'hasl_damaged_buildings','16':'hasl_village_bell',
'17_01':'hasl_dirt_road_joins_night','17_02':'hasl_edge_blocks_night','17_03':'hasl_damaged_buildings_night','17_04':'hasl_village_bell_night',
'18':'hasl_tile_house_damaged','19':'hasl_edge_variants','20_01':'hasl_tile_house_damaged_night','20_02':'hasl_edge_variants_night',
'21':'hasl_curb_stones','22':'hasl_garden_flowerbed','23':'hasl_forest_edge','24_01':'hasl_curb_stones_night',
'24_02':'hasl_garden_flowerbed_night','24_03':'hasl_forest_edge_night','25':'hasl_forge_angled','25_01':'hasl_forge_angled_night'}
status={'01':'다시 그림(v0.5: 풀·흙 밋밋함)','13':'다시 그림(v0.5)','14':'다시 그림(v0.5: 경계가 직선)','19':'다시 그림(v0.5)',
'21':'대체(v0.5 낮은 돌담)','23':'아래쪽 수정(v0.5)','25':'좋음','22':'좋음','18':'좋음','15':'좋음','16':'좋음','02':'좋음(지붕 분리는 안 씀)',
'03':'좋음','04':'좋음','05':'좋음','06':'보통','07':'보통','08':'초안(13장 때 다시)','09':'초안(7장 때 다시)','10':'초안(9·18장 때 다시)','11':'초안(5·12·16장 때 다시)'}
B=O+'/02_backgrounds_hasl_v0.4'; os.makedirs(B+'/sheets')
day=[]
for p in sorted(glob.glob(V+'/sheets/*.png')):
    fn=os.path.basename(p); parts=fn.split('_'); key=parts[0]+('_'+parts[1] if parts[1].isdigit() else '')
    new=f"{key}_{names[key]}.png"; shutil.copy(p,B+'/sheets/'+new)
    if '_' not in key: day.append((key,fn[:-4],p))
shutil.copytree(V+'/sprites',B+'/sprites')
for a,b in [('낮팔레트.hex','palette_day.hex'),('밤팔레트.hex','palette_night.hex'),('사용안내.md','usage_guide.md'),('에셋목록_좌표.json','asset_list_coords.json'),('투명변환_검증.json','alpha_check.json')]:
    shutil.copy(V+'/'+a,B+'/'+b)
C=O+'/03_characters'; os.makedirs(C)
for p in ['assets/reference/theo_key_art.png','assets/reference/character_roster.png','assets/reference/size_test/theo_64.png','assets/reference/size_test/theo_32.png']:
    shutil.copy(F+'/'+p,C)
T=O+'/04_test_scenes'; os.makedirs(T)
for p in glob.glob(F+'/assets/reference/size_test/*.png'):
    if 'theo_' not in p: shutil.copy(p,T)
shutil.copytree(F+'/docs/art/maps',O+'/05_maps'); shutil.copy(F+'/docs/art/journey_map.png',O+'/05_maps')
P=O+'/06_prompts_lists'; os.makedirs(P)
for a,b in [('assets/에셋_요청문구_v2.md','asset_prompts_v2.md'),('assets/그림_프롬프트_전체.md','old_art_prompts_all.md'),
 ('assets/그림_프롬프트_없는캐릭터.md','old_prompts_new_characters.md'),('assets/art_list.csv','art_list.csv'),('assets/monster_list.csv','monster_list.csv'),('assets/ASSET_LIST.md','ASSET_LIST.md')]:
    shutil.copy(F+'/'+a,P+'/'+b)
shutil.copy('/home/claude/hasl_v05_prompt.txt',P)
# overview pages
font=ImageFont.truetype(glob.glob('/usr/share/fonts/**/NotoSansCJK*Bold*',recursive=True)[0] if glob.glob('/usr/share/fonts/**/NotoSansCJK*Bold*',recursive=True) else glob.glob('/usr/share/fonts/**/NotoSerifCJK*Bold*',recursive=True)[0],26)
small=ImageFont.truetype(font.path,20)
os.makedirs(O+'/01_overview')
W=1920; pages=[]; cur=[]; h=0
items=[]
for key,fn,p in day:
    im=Image.open(p).convert('RGBA'); s=2 if im.width*2<=W-80 else 1
    if im.width*s>W-80: s=(W-80)/im.width
    im=im.resize((int(im.width*s),int(im.height*s)),Image.NEAREST)
    items.append((key,fn,im))
page=[];ph=0
for it in items:
    hh=it[2].height+80
    if page and ph+hh>3000: pages.append(page);page=[];ph=0
    page.append(it);ph+=hh
pages.append(page)
for i,pg in enumerate(pages,1):
    H=sum(x[2].height+80 for x in pg)+40
    c=Image.new('RGBA',(W,H),(38,40,46,255)); d=ImageDraw.Draw(c); y=20
    for key,fn,im in pg:
        st=status.get(key,'')
        col=(120,200,120) if st.startswith('좋음') else (240,170,90) if st else (200,200,200)
        d.text((40,y),fn,font=font,fill=(235,235,235)); d.text((40+d.textlength(fn,font=font)+30,y+4),st,font=small,fill=col)
        c.alpha_composite(im,(40,y+50)); y+=im.height+80
    c.convert('RGB').save(f'{O}/01_overview/overview_day_sheets_{i}.png')
print(len(pages))
