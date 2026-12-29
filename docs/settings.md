# 설정 창 항목 정리 (2026-12-13)

설정 창(오른쪽 위 톱니, Esc)에 들어갈 항목을 한곳에 모은다. 저장은 `Settings` Autoload (`scripts/autoload/settings.gd`).
**바꿔도 진행(세이브)은 그대로다.** 기본값·범위는 시제품 점검 때 다시 본다.
새 설정이 생기면 이 표에 먼저 적는다.

## 1. 게임

| 항목 | 기본 | 고를 수 있는 값 | 근거 |
|---|---|---|---|
| 대사 글자 속도 | 보통 | 느리게 / 보통 / 빠르게 / 바로 | `docs/script_review.md` 대화 표시. 코드: `Settings.text_speed`, `Typewriter`, **설정 창에 있음** (2026-12-29) |
| 자동 사용 기준 — 약 (HP) | 20% | 10~50%, 5% 단위 | `player.json` quickslots.items.auto_use |
| 자동 사용 기준 — 빵 (공복률) | 20% | 10~50%, 5% 단위 | 같음 |
| 행동 안내 보이기 | 켬 | 켬 / 끔 | `game_data.md` 행동 안내 |
| 튜토리얼 안내 | 새 게임 때 고름 | 함께 / 그냥 진행 | `tutorial.json` modes |
| 난이도 | 새 게임 때 고름 | 쉬움 / 보통 / 어려움 | `progression.json` difficulty (중간에 바꿀지는 미정) |
| 주인공 이름 | 테오 | 새 게임 때 입력 | `GameState.player_name` |

## 2. 화면

| 항목 | 기본 | 고를 수 있는 값 | 근거 |
|---|---|---|---|
| 창 / 전체 화면 | 전체 화면 | 창 / 전체 화면 | `CLAUDE.md` 4절 |
| 밝기 | 100% | 70~130% | `game_data.md` 환경 설정 |
| 화면 흔들림 | 보통 | 끔 / 약하게 / 보통 | `weapons.json` hit_feel (어지러우면 가로부터 줄임). 코드: `Settings.screen_shake`, **설정 창에 있음** (2026-12-28) |
| 번쩍임 | 보통 | 끔 / 약하게 / 보통 | 맞은 몸의 흰 번쩍, 타격 빛, 막기 불꽃, 패링 불꽃·금빛 테두리, 번개, 레벨 업 빛기둥, 다칠 때 붉은 화면 가장자리, 맞은 뒤 깜빡임에 곱한다. 끄면 안 보임. 머리 위 "!"·"쾅!" 글자는 그대로. 코드: `Settings.flash_strength`, `HitFeel.flash_mult()`, **설정 창에 있음** (2026-12-28) |
| 타격 순간 짧은 확대 | 켬 | 켬 / 끔 | `weapons.json` hit_feel.punch_zoom — 정예·보스에게만 |
| 패링 슬로우 | 켬 | 켬 / 끔 | `weapons.json` combo.parry_anim.success_fx.slow (멀미 나면 끔). 코드: `Settings.parry_slow` (user://settings.cfg [video]) |
| 패링 타이밍 표시 (시험용) | 켬 | 켬 / 끔 | 화면 왼쪽에 "패링 성공 (0.12초 전) / 너무 늦음 / 너무 이름". 코드: `Settings.parry_timing_hint` (settings.cfg [game]), `weapons.json` success_fx.timing_hint |
| 망자 시야 표시 (화면 아래 버튼으로도) | 켬 | 켬 / 끔 | `player.json` hiding.detection.show_cone (숨어 있을 때만) |
| 소리 고리 표시 (화면 아래 버튼으로도) | 켬 | 켬 / 끔 | `player.json` hiding.noise_ring |
| 기본 줌 | 보통 | 보통 / 가깝게 (정수 배율만) | 제안 (2026-12-13, 아직 규칙 없음) |

## 3. 소리

| 항목 | 기본 | 고를 수 있는 값 |
|---|---|---|
| 전체 음량 | 80% | 0~100% |
| 배경음 | 70% | 0~100% |
| 효과음 | 80% | 0~100% |
| 타이핑 소리 | 보통 | 끔 / 작게 / 보통. 코드: `Settings.type_volume`, **설정 창에 있음** (2026-12-29) |
| 발소리 크기 | 보통 | 끔 / 작게 / 보통. 망자가 듣는 거리는 그대로. 코드: `Settings.step_volume`, **설정 창에 있음** (2026-12-29) |
| 주변 소리 크기 | 보통 | 끔 / 작게 / 보통. 바람·새·풀벌레·물결. 코드: `Settings.ambience_volume`, **설정 창에 있음** (2026-12-29) |

## 4. 조작

| 항목 | 기본 | 비고 |
|---|---|---|
| 키 바꾸기 | `CLAUDE.md` 5절 | WASD·Space·마우스는 고정. 바꾸면 기술 칸 글자·행동 안내·버튼 말풍선의 키도 함께 바뀐다 |
| 조작 안내 보기 | — | 키보드·마우스 그림 |

## 5. 언어

| 항목 | 기본 | 고를 수 있는 값 |
|---|---|---|
| 언어 | 컴퓨터 언어 (한국어가 아니면 English) | 한국어 / English |

- "CRITICAL!" 같은 타격 글자는 언어와 상관없이 영어 그대로다.

## 시제품 점검 때 다시 볼 숫자 (설정이 아니라 데이터)

설정 창에는 넣지 않고, 직접 해 보고 문제가 되면 데이터에서 고친다.
- 신성 옵션 비율 `weapons.json` holy_rule.holy_pct_per_power (신성력 × 25%), 낮 비율 day_ratio (0.3)
- 밤 망자 공격 ×1.3·방어 +15% `undead.json` rules.night (너무 아프면 ×1.2)
- 치명타 한도 `crit.cap` (35% 미만), 무기 종류 기본값
- 음식 HP `foods.json` hp_rule (배부름의 1/4, 70% 이상이면 없음)
- 성수·성유 시간 `consumables.json` (60초)
- 각목 거리 1.2m
- 무기 막기 피해 `shields.json` block_rules.weapon_block_damage_taken (50%, 2026-12-14 확정)
- 최대 방어율 `armors.json`·`player.json` defense_cap, `player.json` status.total_caps.defense (70%, 2026-12-14 확정)
- 레벨 차 피해 `progression.json` dmg_level_diff (90·80·65·50%), 레벨 차 HP hp_level_diff (×1.1·1.3·1.6·2.0), 버팀 기준 5레벨 stagger_level_diff
- 패링 슬로우 0.3초·세상 0.5배·테오 0.8배, 재패링 3초 `combo.parry_anim.success_fx`
- 쓰러짐 동화 손실 20% `player.json` save.death_penalty
- 레벨 차가 잘 안 느껴지면: +5 이상에서만 MISS(명중 90%·75%) 검토 (2026-12-13 보류)
- 달의 주기 11일·위상별 달빛(10~25%, 삭 10%)·망자 강화(×1.0~1.4) `player.json` moon_cycle
- 소리 거리 표 `player.json` noise_m (밤 걷기 6m·달리기 14m·싸움 15m, 부딪힘 2.5/7m·5/12m, 쇠 1.5배, 벽 너머 70%)
- 걷기 초당 4.0m, 살금 걷기 속도 0.4배(초당 1.6m)·소리 0.35배 `player.json` sneak
- **밤 망자 시야 — 지금은 너무 쉽다 (2026-12-17 사용자: 따돌리기가 너무 쉽다. 실제 플레이 뒤 결정)**: 지금 90°·밤 5m·붉은 눈 1.5초. 후보 ① 시야각 90° → 70~75°, 밤 거리 5m → 6.5m (잉크 6m보다 길어지니 잉크를 7.5m로 함께 올림) ② 각도·거리는 두고 붉은 눈 1.5초 → 1.0초, 서 있는 망자가 가끔 고개를 좌우로 돌림(두리번 순찰) ③ 둘 섞기. `player.json` hiding.detection
- **따돌리기 후보 (2026-12-17, 실제 플레이 뒤 결정)**: 놓치려면 시야에서 3초 + 소리 없음, 놓친 자리 8m를 12초 수색(숨을 곳 들여다봄), 쫓기 시작할 때 울음으로 10m 안 망자 부르기. 이동 속도는 그대로 (사용자: 속도는 문제없음)
- 낮 망자 눈 12m·120° `player.json` hiding.day_night_senses, 밭 이동 75%·바람 주기 `data/terrain.json`, 수성전 10분·물결 3·바리케이드 내구 `quests.json` siege_buddlemok
