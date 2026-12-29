# 배경음 (2026-12-06 확정)
- 게임에 쓰는 곡만 `bgm/`에 남김. 장면 → 파일 표: `data/bgm.json` (장면마다 한 곡).
- 원본 전체는 /home/claude/music_library/ 에 보관 (게임 만들며 바꿀 수 있게, 지우지 않음).
- 라이선스
  - Tallbeard / Abstraction (CC0, 크레딧 선택 "Abstraction"): shadow_lurking, vgma_challenge_11/15, boss_cloak_of_darkness_* (보스전 3단계), ludum_dare_32_05, ludum_dare_38_10, troubadeck_36. LICENSE_tallbeard_abstraction_CC0.txt
  - AlkaKrab (상업 사용 가능, 크레딧 선택, 원본 그대로 재배포·판매 금지, 리믹스는 허락 필요, 오픈소스 공개 시 따로 허락): medieval_vol_2_1_loop, medieval_vol_2_6_loop, medieval_vol_2_8, throne_of_storms, darkwood_path, moonspire, emberlight. LICENSE_alkakrab_medieval_vol2.pdf (Fantasy 곡들은 같은 작가라 같은 조건으로 보고, itch 페이지에서 한 번 확인할 것)
  - Lisette Amago (로열티 프리, 라이선스 파일 없음): the_daily_brew_tavern_loop, elkmire_keep_loop
- 반복용 버전이 없는 원곡(throne_of_storms, darkwood_path, moonspire, emberlight)은 반복 이음새가 들리면 끝부분을 다듬는다.

## 전투 (보스가 아닌 싸움, 2026-12-29)
| 쓰임 | 파일 | 곡 | 라이선스 | 출처 |
|---|---|---|---|---|
| 보통 싸움 (combat) | combat_randommind_medieval_battle.mp3 | RandomMind "Medieval: Battle" | CC0 | https://opengameart.org/content/medieval-battle |
| 수가 많거나 쫓기는 싸움 (combat_horde) | combat_eldritch_grim_massive_hunt.ogg | Eldritch Grim "Massive Battle" (massive_hunt) | CC0 | https://opengameart.org/content/massive-battle |
| 엘리트 적 (combat_elite) | combat_peastman_battle.ogg | Peter Eastman "Battle Music" | **CC BY 3.0 — 크레딧 필수: "Music: Peter Eastman"** | https://opengameart.org/content/battle-music-0 |

- 세 곡 모두 반복. combat_elite는 0:04.6 ~ 1:28.6 구간만 되풀이한다 (파일은 그대로, `data/bgm.json` loop_from_s·loop_to_s).
- 1장 습격(raid)은 Throne of Storms 그대로.

## 보스전 (2026-12-06)
- Tallbeard 'Week 4 - Cloak of Darkness' STAGE 1·2·3 + 이음 곡 2개(STAGE 2 TRANS, STAGE 3 TRANS). 어두운 전자음 계열. 보스 체력 60%·30%에서 단계가 바뀜 (data/bgm.json boss.phases). 이전 보스곡 VGMA Challenge 10은 bgm/에서 뺌 (보관함에 있음).

## 후보곡 보관 (reserve/)
- 아직 장면을 정하지 않았지만 쓸 곡. data/bgm.json의 reserve 목록.
- VGMA Challenge 02 (Tallbeard, CC0, 약 21초 반복) — 2026-12-06 사용자 선택
