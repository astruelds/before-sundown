import csv,os,shutil
SRC='/home/claude/audio_in/sounds'; OUT='/home/claude/sfx_pack/before_sundown_sfx_plinkfx'
shutil.rmtree('/home/claude/sfx_pack',ignore_errors=True)
# (src, new_folder, new_name, use, grade)  grade: 사용=UI·게임 신호로 그대로 / 임시=실제 소리 대신 임시로, 녹음 소리로 교체 권장 / 후보=들어 보고 결정
M=[
# UI
('ui/select','ui','sfx_ui_select','메뉴 커서 이동','사용'),('ui/select-soft','ui','sfx_ui_select_soft','목록 넘기기(가볍게)','사용'),
('ui/confirm','ui','sfx_ui_confirm','결정','사용'),('ui/cancel','ui','sfx_ui_cancel','취소·뒤로','사용'),
('ui/click','ui','sfx_ui_click','버튼 클릭','사용'),('ui/hover','ui','sfx_ui_hover','마우스 올림','사용'),
('ui/menu-open','ui','sfx_ui_menu_open','메뉴 열기(가방·장비·일지)','사용'),('ui/menu-close','ui','sfx_ui_menu_close','메뉴 닫기','사용'),
('ui/page-turn','ui','sfx_ui_page_turn','일지·편지·도감 넘기기','사용'),('ui/error','ui','sfx_ui_error','할 수 없는 행동','사용'),
('ui/deny','ui','sfx_ui_deny','구매 불가·잠김','사용'),('ui/notify','ui','sfx_ui_notify','알림(NEW 표시)','사용'),
('ui/toggle-on','ui','sfx_ui_toggle_on','설정 켜기','사용'),('ui/toggle-off','ui','sfx_ui_toggle_off','설정 끄기','사용'),
('ui/type','ui','sfx_ui_text_blip','대화 글자 출력','후보'),('ui/drag-start','ui','sfx_ui_drag','아이템 집기(가방)','사용'),
('ui/drop','ui','sfx_ui_drop','아이템 놓기(가방)','사용'),('ui/trash','ui','sfx_ui_discard','아이템 버리기','사용'),
('ui/success','ui','sfx_ui_success','제작·의뢰 완료','사용'),
# 알림·징글
('alert/quest-new','jingle','sfx_quest_new','새 퀘스트','사용'),('jingle/level-complete','jingle','sfx_quest_complete','퀘스트 완료','사용'),
('jingle/checkpoint','jingle','sfx_save','저장(모닥불·쉼터)','사용'),('jingle/secret-found','jingle','sfx_secret_found','숨은 물건·편지 발견','사용'),
('jingle/achievement','jingle','sfx_bestiary_new','도감 새 항목','후보'),('jingle/game-over','jingle','sfx_game_over','게임 오버','후보'),
('jingle/boss-intro','jingle','sfx_boss_intro','보스 등장','후보'),('jingle/victory','jingle','sfx_boss_defeated','보스 처치','후보'),
('alert/low-health','alert','sfx_low_health','체력 낮음 경고','사용'),('alert/heartbeat','alert','sfx_heartbeat','숨 참기·수색 버티기 긴장','사용'),
('alert/warning','alert','sfx_warning','해 질 녘 경고','후보'),('alert/ding-correct','alert','sfx_puzzle_correct','별자리판·문양 맞춤(17·5장)','사용'),
('alert/buzzer-wrong','alert','sfx_puzzle_wrong','퍼즐 틀림','사용'),
# 획득·성장
('pickup/pickup-item','pickup','sfx_pickup_item','물건 줍기','사용'),('pickup/pickup-soft','pickup','sfx_pickup_soft','약초·작은 물건 줍기','사용'),
('pickup/coin','pickup','sfx_coin','은화 1개','사용'),('pickup/coin-bag','pickup','sfx_coin_bag','은화 여러 개','사용'),
('pickup/key','pickup','sfx_key','열쇠 얻음','사용'),('pickup/eat','pickup','sfx_eat','음식 먹기','사용'),
('pickup/potion-drink','pickup','sfx_drink','물약·성수 마시기','사용'),('pickup/equip','pickup','sfx_equip','장비 착용','사용'),
('pickup/loot-rare','pickup','sfx_loot_rare','미스릴·고급 장비 획득','사용'),('pickup/xp-orb','pickup','sfx_xp','경험치','후보'),
('powerup/level-up','growth','sfx_level_up','레벨 업','사용'),('powerup/heal','growth','sfx_heal','회복(핍 치료·쉼터)','사용'),
('powerup/unlock','growth','sfx_skill_unlock','기술 배움','사용'),('powerup/shield-on','growth','sfx_buff_on','기도·보호 시작','후보'),
('powerup/shield-off','growth','sfx_buff_off','보호 끝','후보'),
# 장치·사물
('mechanic/chest-open','object','sfx_chest_open','상자 열기','사용'),('mechanic/door-open','object','sfx_door_open','문 열기','임시'),
('mechanic/door-close','object','sfx_door_close','문 닫기','임시'),('mechanic/door-heavy','object','sfx_door_heavy','성문·쇠문','임시'),
('mechanic/lock-open','object','sfx_lock_open','자물쇠 풀림','사용'),('mechanic/locked','object','sfx_locked','잠긴 문','사용'),
('mechanic/lever','object','sfx_lever','수문·장치 손잡이(9·12장)','사용'),('world/crate-break','object','sfx_crate_break','상자 부서짐','임시'),
('world/pot-break','object','sfx_pot_break','항아리 깨짐','임시'),('world/glass-break','object','sfx_glass_break','거울·유리 깨짐','임시'),
('world/rock-crumble','object','sfx_rock_crumble','낙석·무너짐(10·12장)','임시'),('world/metal-clang','object','sfx_metal_clang','대장간 망치·쇠 부딪힘','임시'),
('world/fire-crackle','object','sfx_fire_crackle','모닥불·화덕(반복)','임시'),('world/ignite','object','sfx_ignite','등불·화로 켜기','사용'),
('world/thud','object','sfx_thud','무거운 것 떨어짐','임시'),('world/water-drop','object','sfx_water_drop','동굴 물방울','임시'),
('world/splash','object','sfx_splash','물에 빠짐·물웅덩이','임시'),('world/bubble','object','sfx_bubble','늪 거품(13장)','후보'),
# 발소리
('footstep/step-grass','footstep','sfx_step_grass','풀밭','임시'),('footstep/step-gravel','footstep','sfx_step_gravel','자갈길','임시'),
('footstep/step-stone','footstep','sfx_step_stone','돌바닥·성채','임시'),('footstep/step-wood','footstep','sfx_step_wood','나무 바닥·다리','임시'),
('footstep/step-water','footstep','sfx_step_water','얕은 물·늪','임시'),('footstep/step-mud','footstep','sfx_step_mud','진흙','임시'),
('footstep/step-sand','footstep','sfx_step_dirt','흙길(모래 소리로 대신)','임시'),('footstep/step-metal','footstep','sfx_step_metal','철판 바닥(12장)','임시'),
('footstep/step-heavy','footstep','sfx_step_heavy','보스·거대 망자 발소리','임시'),
# 전투
('world/swing','combat','sfx_swing','휘두르기(한손)','임시'),('world/whoosh','combat','sfx_swing_heavy','휘두르기(양손)','임시'),
('world/toss','combat','sfx_throw','던지기','임시'),('world/dash','combat','sfx_roll','구르기','후보'),
('hit/sword-draw','combat','sfx_sword_draw','칼 뽑기','임시'),('hit/sword-hit','combat','sfx_hit_blade','칼날 명중','임시'),
('hit/sword-clash','combat','sfx_parry','받아치기·칼 부딪힘','임시'),('hit/block','combat','sfx_block','방패 막기','임시'),
('hit/hit-light','combat','sfx_hit_light','가벼운 타격','임시'),('hit/hit-heavy','combat','sfx_hit_heavy','무거운 타격(망치·도끼)','임시'),
('hit/stab','combat','sfx_hit_stab','찌르기(핍 단검)','임시'),('hit/crit','combat','sfx_hit_crit','치명타','후보'),
('hit/hurt','combat','sfx_player_hurt','테오 맞음','임시'),('hit/body-fall','combat','sfx_body_fall','쓰러짐','임시'),
('hit/enemy-hit','combat','sfx_enemy_hit','적 맞음','임시'),('hit/enemy-die','combat','sfx_enemy_die','적 쓰러짐','임시'),
('hit/arrow-hit','combat','sfx_arrow_hit','화살 명중','임시'),('shoot/bow-twang','combat','sfx_bow_shoot','활 쏘기(산적 궁수)','임시'),
('hit/stomp','combat','sfx_stomp','보스 내려찍기','임시'),('hit/kick','combat','sfx_kick','발차기·방패 밀기','임시'),
('jump/land-heavy','combat','sfx_land_heavy','보스 착지·도약 후','임시'),
# 망자·짐승
('creature/zombie-groan','creature','sfx_undead_groan','망자 신음','임시'),('creature/ghost-moan','creature','sfx_spirit_moan','망령','임시'),
('creature/creature-hurt','creature','sfx_creature_hurt','짐승 맞음','임시'),('creature/creature-die','creature','sfx_creature_die','짐승 쓰러짐','임시'),
('creature/growl-small','creature','sfx_growl','들개·늑대 으르렁, 발리 경고','임시'),('creature/dog-bark','creature','sfx_dog_bark','발리 짖기','임시'),
('creature/cat-meow','creature','sfx_cat_meow','잉크','임시'),('creature/bat-flap','creature','sfx_bat_flap','박쥐','임시'),
('creature/roar','creature','sfx_roar','보스 포효','임시'),('creature/slime-blob','creature','sfx_ooze','늪 진흙덩이','임시'),
('nature/frog-croak','creature','sfx_toad','변이 두꺼비','임시'),('creature/chirp','creature','sfx_crow','까마귀(대신)','후보'),
# 공포·마법
('horror/chains-rattle','horror','sfx_chains','그레이브 쇠사슬','임시'),('horror/dread-drone','horror','sfx_dread_drone','보라 장막·불길한 기운(반복)','후보'),
('horror/whisper','horror','sfx_whisper','거울·칼렙의 속삭임','후보'),('horror/horror-sting','horror','sfx_horror_sting','놀람 연출','후보'),
('horror/music-box','horror','sfx_music_box','회상·왕비 장면','후보'),
('magic/dispel','magic','sfx_purify','성수·기도로 망자를 쉬게 함','후보'),('magic/curse','magic','sfx_veil','보라 장막 생김','후보'),
('magic/summon','magic','sfx_summon','망자 소환(사제·칼렙)','후보'),('magic/spell-cast','magic','sfx_spell_cast','주문(모르베인·사제)','후보'),
('magic/sparkle','magic','sfx_sparkle','반짝이는 물건','사용'),('magic/harp','magic','sfx_prayer_light','기도의 빛','후보'),
('magic/portal','magic','sfx_mirror','거울 작동','후보'),('magic/fireball','magic','sfx_fire_line','검은 기사 불길','후보'),
# 일·자연
('farm/dig','work','sfx_dig','삽으로 파기(무덤)','임시'),('farm/axe-chop','work','sfx_axe_chop','도끼질·장작','임시'),
('farm/pickaxe-mine','work','sfx_pickaxe','곡괭이(12장)','임시'),('farm/tree-fall','work','sfx_tree_fall','나무 쓰러짐','후보'),
('farm/harvest','work','sfx_harvest','약초 캐기','후보'),
('nature/bird-chirp','ambient','sfx_amb_birds','낮 새소리','후보'),('nature/leaf-rustle','ambient','sfx_leaf_rustle','덤불 스침·숨기','임시'),
('nature/rain-loop','ambient','sfx_amb_rain','비(반복)','후보'),('nature/thunder-crack','ambient','sfx_thunder','천둥','후보'),
('nature/thunder-far','ambient','sfx_thunder_far','먼 천둥','후보'),('nature/wind-loop','ambient','sfx_amb_wind','바람(반복)','후보'),
('world/wind','ambient','sfx_wind_gust','돌풍','후보'),('nature/stone-drop','ambient','sfx_stone_drop','돌 떨어짐','후보'),
('nature/dive-splash','ambient','sfx_dive_splash','물에 뛰어듦','후보'),
# 폭발
('explosion/bomb-fuse','combat','sfx_fuse','화약 광부 심지(12장)','임시'),('explosion/explosion-small','combat','sfx_explosion','화약 광부 폭발','임시'),
('explosion/debris','combat','sfx_debris','파편','후보'),
]
rows=[]
for src,fol,name,use,grade in M:
    s=f'{SRC}/{src}.wav'; assert os.path.exists(s),s
    os.makedirs(f'{OUT}/{fol}',exist_ok=True); shutil.copy(s,f'{OUT}/{fol}/{name}.wav')
    rows.append([f'{fol}/{name}.wav',use,grade,f'sounds/{src}.wav'])
used={r[3] for r in rows}
import glob
skipped=sorted(p.replace(SRC+'/','sounds/') for p in glob.glob(SRC+'/*/*.wav') if p.replace(SRC+'/','sounds/') not in used)
with open(f'{OUT}/sfx_list.csv','w',newline='',encoding='utf-8-sig') as f:
    w=csv.writer(f); w.writerow(['파일','게임에서 쓰는 곳','판정','plinkfx 원본'])
    w.writerows(rows)
with open(f'{OUT}/license_log.csv','w',newline='',encoding='utf-8-sig') as f:
    w=csv.writer(f); w.writerow(['파일','출처','라이선스','작성자','크레딧 필요','비고'])
    for r in rows: w.writerow([r[0],'plinkfx (github.com/maximilianfeix/plinkfx)','CC0 (저장소 LICENSE로 최종 확인 필요)','maximilianfeix','아니요(CC0)',r[3]])
with open(f'{OUT}/skipped.txt','w',encoding='utf-8') as f: f.write('\n'.join(skipped))
from collections import Counter
print(len(rows),len(skipped),Counter(r[2] for r in rows))
