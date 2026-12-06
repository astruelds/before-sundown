# 역마차·역참 장면 도구 (2026-12-04)
게임에 쓸 원본 그림과 미리보기 GIF를 만드는 스크립트. 작업 환경 경로(/home/claude/...)를 그대로 쓰고 있으니 옮길 때 맨 위 경로만 고친다.

| 스크립트 | 하는 일 |
|---|---|
| coach_compose.py | 마차 + 말 + 앞쪽 채 + 마부 + 고삐 합성 (뒤쪽 채는 말에 가려짐) |
| station_layout.py | 역참 표준 배치(2배 배경), 역참 7곳 말 털색·자리 표 `STATIONS`, 낮/밤 시안 |
| station_boarding.py | 여관 문 -> 인사·답례 -> 마차 뒤 -> 사다리 -> 출발 |
| station_arrival.py | 서쪽에서 도착 -> 말 숨참 -> 하차 -> 인사·답례 -> 여관으로 |
| make_departure.py / make_arrival.py | 배경 없는 탑승·도착 (초록 바탕) |
| coach_anim.py | 바퀴 살 다시 그리기 (참고 그림 마차용, 지금은 PixelLab 굴러가기 사용) |

## 쓰는 그림 (assets/)
- 마차: vehicles/stagecoach/coach_v4_200/roll_east_fixed/ (채 고정), roll_west/
- 말: vehicles/stagecoach/horse/rotations(8방향), horse/anim/ (rest_* 대기 5방향, run2_* 달리기, breath_* 숨참·땀)
- 마부: characters_pixellab/coachman/ (rotations 서 있기, sit_x125/ 앉은 대기·모자 인사 125%)
- 테오 사다리: characters_pixellab/teo_extra/climb_ladder_south/
- 역참: backgrounds/station/ (여관·문 3단계·간판), previews/ (확정 미리보기)
- 바닥: backgrounds/v0.8 (27 풀, 28 흙, 29 경계, 19 작은 돌 경계, 30 자갈, 62 바위+65 그림자, 70 장식, 05 울타리, 04 건초) — 2배로 사용
