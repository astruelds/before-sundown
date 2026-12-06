# 역마차 (2026-12-04)

## 쓰는 파일
| 부품 | 경로 | 비고 |
|---|---|---|
| 마차 대기 | coach_v4_200/roll_east_fixed/roll_e_00.png | 200x200, 동쪽. PixelLab 8방향 (칸 이름 N = 실제 서쪽) |
| 마차 굴러감 | coach_v4_200/roll_east_fixed/roll_e_00~08.png | 채 흔들림을 0번 프레임으로 고정 |
| 서쪽 굴러감 | coach_v4_200/roll_west/ | 받은 그대로 |
| 말 대기 | (horse_anim) rest_e2_00~08 | 160x160 |
| 말 달림 | (horse_anim) run2_00~07 | 156 -> 160 캔버스 (0,0) 배치. 걷기 나오면 교체 |
| 마부 | characters_pixellab/coachman/sit_x125/sit_east_0,1 | 125%. 대기·달림 모두 이 2프레임 |
| 마부 모자 인사 | characters_pixellab/coachman/sit_x125/tiphat_east_0~4 | 0→4→0 재생 |
| 말 숨참(땀) | (horse_anim) breath_00~07 | 156 캔버스 -> 160에 (2,2) 배치 |
| 합성 | pack_tools/coach_compose.py | 마차 -> 말 -> 앞쪽(아래) 채 -> 마부 -> 고삐. 뒤쪽 채는 말에 가려짐 |

## 장면 (확정 2026-12-04: 탈 때·내릴 때 모두 인사·답례 포함)
- 탑승: 테오가 마차 뒤쪽 줄(마차 발선보다 12px 위)로 걸어가 바퀴 사이로 다리만 보임
  -> 문 위치(마차 x+72)에서 사다리 오르기(climb, 남쪽) 20px만 올라가 사라짐 (머리가 지붕 위로 안 나오게)
  -> 차체 1px 출렁 -> 잠시 대기 -> 바퀴 굴러가며 천천히 출발, 점점 빨라져 화면 밖으로
- 탑승 전: 마부가 보이는 자리(x=34)에서 멈춰 꾸벅 인사(crouch_right_02 -> pickup_right_02) -> 마부 모자 답례
- 하차: 도착·감속 -> 말 숨참(땀) -> 사다리 거꾸로 내려옴 -> 뒤쪽 줄로 걸어 나옴 -> x=34에서 돌아서 인사·답례 -> 왼쪽으로 떠남
- 미리보기: c01_review/coach_departure.gif, coach_arrival.gif (pack_tools/make_departure.py, make_arrival.py)

## 남은 것
- 말 걷기 (east, west) -> 달림 대신 교체
- 바퀴 옆 1~2px 채 잔재 정리
- 서쪽 합성 (좌우 반전 + 서쪽 굴러감)
