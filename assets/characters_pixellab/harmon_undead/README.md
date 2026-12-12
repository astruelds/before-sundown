# 망자 하몬 (2장 보스) — 그림 정리 (2026-12-06)

PixelLab 원본은 `pixellab_raw/`에 있다. 다시 만들 때는 아래 순서로 돌린다.

```
python3 tools/art_pipeline/build_harmon.py <망자 zip 푼 폴더> <이장 zip 푼 폴더> assets/characters_pixellab
python3 tools/art_pipeline/harmon_overrides.py assets/characters_pixellab/harmon_undead <동작> <방향> <gif> [--fix-staff-gold]
python3 tools/art_pipeline/build_harmon_attacks.py assets/characters_pixellab/harmon_undead
```

- 한 방향만 다시 뽑았을 때는 `harmon_overrides.py`만 돌린다. 빨간 눈, 100 캔버스 맞춤, 좌우 반대 방향까지 만든다.
- 마지막에 `build_harmon_attacks.py`를 다시 돌린다.

## 폴더

| 폴더 | 내용 |
|---|---|
| `frames/<동작>/<방향>/00.png…` | 100x100, 발 위치 같음. 8방향 (west·north-west·south-west는 좌우 반전) |
| `frames/bite/` | 물기 4프레임 (잡기 5번 프레임에서 머리만 앞아래로 1~2px + 입 앞 충격 별) |
| `fx/staff_ground_<방향>.png` | 바닥에 떨어진 지팡이 |
| `fx/hit_star.png` | 타격 표시 (물기·내려치기·휘두르기 공통). 맞는 순간 2프레임 중 첫 프레임에만. 북·북동·북서로 공격할 때는 맞는 곳이 몸에 가려 표시 없음 |
| `fx/_old_unused/` | 쓰지 않는 예전 안 (날아가는 초승달, 땅 충격파) |
| `harmon_attack_seq.json` | 방향별 프레임 순서·시간·이동·판정 프레임·별 위치. Godot은 이것을 그대로 재생 |
| `preview/` | 확인용 gif |
| `grab/` | 처음 만든 동쪽 시안 (걸어 나가 잡기, 줍기) |

## 동작

| 동작 | 눈 | 내용 |
|---|---|---|
| `idle` / `walk` | 어두움 | 평소 (싸우기 전) |
| `idle_red` / `walk_red` | 빨강 | 싸우는 중 |
| `staff_slam` | 빨강 | 지팡이를 들어 0.45초 멈춤 → 앞으로 내려침 (7프레임 판정). 맞는 순간 같은 그림 2프레임: 첫 번째만 지팡이 끝 타격 표시 |
| `staff_sweep` | 빨강 | 뒤로 당겨 0.45초 멈춤 → 옆으로 휘두름 (5~7프레임 판정). 6프레임을 2번: 첫 번째만 지팡이 끝 타격 표시. 날아가는 것 없음 |
| `bell_ring` | 빨강 | 종 들고 0.4초 멈춤 → 두 번 흔듦 → 마을 망자 2마리 부름 |
| `bite_attack` (seq.json) | 빨강 | 걷기 1~5 → 잡기 3~6(두 팔 들고 0.45초 멈춤) → 물기 2번 → 빈틈 0.35초 → 일어남 |
| `pickup` (seq.json) | 빨강 | 지팡이 없이 숙여 줍기 → 지팡이 든 대기 |
| `crouch` / `crouch_red` | | 웅크림 (맞았을 때 휘청) |
| `death` | 어두움 | 뒤로 쓰러짐. 마지막 프레임 1초 |

## 타격 판정

- 타격 표시는 **실제로 맞았을 때만** 그린다. 표시 자리(반지름 7px 원)가 테오의 맞는 범위와 겹치면 맞음.
- 피하거나 빗나가면 표시가 없다.
- `preview/`의 gif는 맞았다고 치고 그린 것이다.

## 지팡이 던지기

- 잡기에서 두 팔을 드는 순간 지팡이가 사라진다. 그 순간 공격 반대쪽 1m(32px) 바닥에 `staff_ground`가 나타난다 (날아가는 그림 없음).
- 잡기가 끝나면 하몬이 그쪽으로 걸어가 줍는다. 줍기 전까지는 내려치기와 휘두르기를 못 쓴다 (반격 기회).
- **북동·북서**는 지팡이를 던지지 않고 든 채 잡는다. 그래서 줍기도 없다.
- 줍기 3번째 프레임부터 바닥 지팡이를 지운다.

## 아직 남은 것

- 줍기 동쪽 외의 방향은 일어날 때 손에 지팡이가 없다가, 대기에서 생긴다 (한 프레임 튐).
- 지팡이 없이 걷기 (주우러 갈 때). 지금은 `walk_red`를 쓰면 지팡이가 보인다.
