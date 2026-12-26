# 맥북에 올릴 것 (sync39 이후, 2026-12-08)
맥에 덮어쓰기 전에 md5·수정 시각을 sync39 때 것과 비교할 것.

## 규칙·데이터
- data/weapons.json, shields.json, player.json, medicines.json, shops.json, throwables.json, loot.json, undead.json, foods.json, **tutorial.json, teo_names.json (새로)**
- docs/game_data.md (무기 트리·공격선·3타 연속·치명타·패링·기술·던지기·HP/체력·상점·몬스터 레벨), CLAUDE.md, docs/story.md, docs/bag_items.md, docs/quickslot_icons.md, docs/character_motion_list.md
- docs/print/캐릭터_세부동작_작업표.pdf

## 도구
- tools/art_pipeline/ (hud_mock_bottom, slash_trail, shield_variants, axe_head_flip, axe_fill_missing, spin_projectile, build_man1(_b), build_teo_axe), tools/motion_pdf/, tools/monster_stats.py

## 그림
- assets/fx/slash, fx/crit, fx/throw, fx/preview
- assets/palettes/
- assets/characters_pixellab/: teo_set_* (club, battleaxe, greataxe, greatsword, shield, old_1h, README), **teo_set_axe (완성)**, teo_set_hammer (원본만), villager_man1
- 잉크 crouched_trembling

## 맥북 연결 때 할 일 (2026-12-08)
- 본편: 위 목록 전부 올리기 (맥 파일 md5·시각 먼저 비교)
- 딴 게임: docs/spinoff_gugudan.md + 테오 북쪽 걷기·공격·맞기, fx/slash, fx/impact, 색표를 꾸러미(zip)로 → 새 창에서 구구단 게임 시작

## 2026-12-08 밤 — sync40으로 맥에 올림
- sync39 이후 바뀐 파일 전부(8천여 개, 약 48MB): data, docs, tools, assets/fx(slash·impact·thrust·throw·preview), 테오 세트(도끼·망치·대검·방패·방패 평평·각목 등), villager_man1, ink
- 맥 쪽은 sync39 이후 손댄 파일 없음(모두 sync39 풀던 시각) → 그대로 덮어씀
- 딴 게임 꾸러미: 구구단_꾸러미.zip (새 창에서 시작)

## 2026-12-12 — 맥에 아직 안 올림 (다음 맥북 연결 때 sync41)
- 타격감(축소·흰 번쩍·멈춤·경직·흔들림·세기 5단계·빨간 !), 맞는 동작 임시, 버팀, 먼저 때린 쪽 판정, 4타 날아가 넘어짐·일어남
- 방패 던지기·받기(throw_spin, catch_spin), 은·미스릴 돌아옴, 맨손 규칙
- 망치 플라잉킥, 대검 1·2타 손봄(동 2타, 북동 1타), 도끼 남동 1·2·3타 다시 짬, 맞는 장 무기 잔상(대검·도끼·방패)
- 공격선 진하기 30%, 무기 이동선 원호 방식, 도구: weapon_followthrough.py, shield_throw_spin.py, attack_preview.py

## PixelLab 할 일 (크레딧 1월 3일 이후)
1. 도끼 든 플라잉킥 (동·북동·남동·남·북)
2. 어깨에 멘 망치 세트 → 망치 공격 1·2·3타, 막기, 일어나기
3. 각목 세트: 공격 1·2타, 발차기 다른 방향, 막기, 일어나기, 플라잉킥
4. 몬스터 맞는 동작(Taking Punch), 몬스터 일어나기
5. 맨손: 대기, 주먹 1·2타, 발차기 두 번, 맨손 플라잉킥, 막기, 맞기, 줍기
6. 검은 기사 동작 전부(지금은 대기·걷기·칼 들어올리기 1방향만)
7. (선택) 대검 플라잉킥 칼 사라지는 장, 방패 플라잉킥 방패 사라지는 장, 망치 플라잉킥 남·북 망치 없음
- 새 캐릭터 23묶음(PixelLab 원본): assets/characters_pixellab/pixellab_raw_2026-12-12/ (약 44MB) — 목록.json에 묶음별 캐릭터·동작·방향 수
- 새 캐릭터 21명 게임용 프레임: assets/characters_pixellab/<영문>_v2 등 (build_npc_batch.py, 각 frames/report.json에 모습·동작·방향)

## 2026-12-26 — 극본 점검판 반영 (웹에서 맥에 직접 올림)
- docs/script_review.md (새로): Claude Doc 「해 지기 전에 — 극본 점검판」 내보낸 것, 프롤로그~8장 손봄. 장면·대사의 기준
- docs/script_changes_2026-12.md (새로): 바뀐 규칙·데이터만 모은 목록. story.md·data/*.json·코드는 이 목록대로 반영할 것
- docs/art/maps/map_ch07.jpg: 덫에 걸린 사냥꾼들을 야영지 바로 북쪽으로 옮김
- 맥에서 반영 끝 (Claude Code): story.md·characters.md·data/*.json, 읽을거리·먼지·사다리·타이밍 바·별 평가·야영·멧돼지 코드. 남은 것: 6장 지도 다시 그리기
