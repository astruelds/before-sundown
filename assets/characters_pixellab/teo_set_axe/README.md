# 테오 양날 도끼 세트 (2026-12-08)
무기 하나만 든다(양손). 양날이라 날 방향 문제 없음. 재료는 쇠 6색 바꾸기.
- `frames/<동작>/<방향>/NN.png`, 원본·반전 기록 `frames/report.json`. 도끼가 거의 안 보이던 프레임 20곳은 앞뒤 프레임의 도끼 머리를 몸 뒤로 붙여 고침(`tools/art_pipeline/axe_fill_missing.py`), 고치기 전 = 작업 폴더 백업.
- `pixellab_raw/` 받은 원본, `preview/` 확인용 gif·png.

| 쓰임 | 그림 (frames/) |
|---|---|
| 대기·걷기·달리기 | idle, walk, run |
| 상단 들기 | guard_raise |
| 1타 내려치기 / 2타 가로베기 / 3타 한 바퀴 | atk1_chop, atk2_cross, atk3_spin (박자는 weapons.json combo.frame_timing) |
| 패링 | atk2_cross 앞 절반(0~4), 성공 후 0.6초 안 좌클릭 = 뒤 절반(5~8) 확정 치명타 반격 |
| 도약 내려찍기 (기술) | run + sk_jump_slam 3~9 (5~7프레임 12px 포물선, 남쪽은 남동 그림) |
| 뱅글뱅글 베기 (기술) | atk3_spin ×2, 1.4배 빠르게 |
| 달려 베기 (Shift+좌클릭) | sk_dash_slash (북서 = 북동 반전) |
| 무기 던지기 (기술) | throw + `assets/fx/throw/` 공통 소용돌이 + axe_icon_32 |
| 맞기·쓰러짐 | hurt, death |
| 막기 (F) | block — 4~8프레임 반복 유지 |
| 구르기 (Space) | dodge_flip — 앞구르기 공중제비, 착지 프레임에 도끼 없던 방향은 대기 첫 프레임으로 |
| 무기 던지기 | throw (5방향 원본 + 반전, 놓은 뒤 빈손) |
| **완성** | 2026-12-08 모든 동작 갖춤 |

- 2026-12-08: 무기 던지기는 빈손 테오 공통 던지기 동작을 쓴다. 이 세트의 throw 폴더는 쓰지 않고 보관만.
