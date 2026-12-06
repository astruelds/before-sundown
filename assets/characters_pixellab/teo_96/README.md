# 테오 PixelLab 합격본 (숨 쉬기·걷기·달리기)

- sprites/c01/teo/: idle(4)·walk(6)·run(6)·crouch(5) × down/up/right.
- **캔버스 96×96, 발 기준점 foot = (48,79).** PixelLab 원본 크기를 그대로 쓴다(자르지 않음). 달리기·공격처럼 몸이 캔버스 밖으로 나가는 동작이 있어 64×64로 자르면 발이나 팔이 잘린다. Godot에서는 offset (-48,-79). 앞서 받은 64×64 걷기 파일(teo_walk_pixellab_v1)은 이것으로 대체한다.
- 92×92로 나온 동작은 가운데에 2픽셀 여백을 더해 96×96으로 맞춘다.
- 색: 48장 모두 원본 테오 16색만, 반투명 없음.
- 권장 FPS: idle 5, walk 9, run 12. 모두 반복. 왼쪽은 right를 좌우 반전(공격만 예외로 West를 따로).
- 시트: c01_teo_idle/walk/run.png (칸 96×96, 간격 8px, 행 = down/up/right).
- crouch: 마지막 프레임에서 발이 3~4픽셀 떠 있어 발이 땅(y=79)에 닿도록 아래로 내림(metadata의 feet_aligned_dy). 재생 후 마지막 프레임 유지 = 숨기·숨 참기 자세.

## 웅크리기 마지막 프레임을 함께 쓰는 곳 (결정)
- 숨기·숨 참기: crouch 재생 후 마지막 프레임 유지. 숨은 동안 테오를 조금 어둡게(modulate 0.8), 숨 참기 중에는 숨 게이지 표시, 오래 참으면 1픽셀 떨림(좌우 흔들기).
- 앉아 쉬기(rest_sit): 모닥불·쉼터에서 crouch 마지막 프레임을 그대로 사용. 별도 동작을 만들지 않는다.

## 맞음·밀려남 (hurt, PixelLab Reactions "taking punch")
- down 6 / up 6 / right 5 프레임. 약한 공격은 1~2프레임만, 큰 공격은 끝까지(14fps).
- 원본의 타격 파편(작은 점)은 지웠고, 테오 16색 밖의 색은 가장 가까운 16색으로 맞췄다.
- right 6프레임은 몸 뒤에 먼지 구름이 붙어 있어 뺐다(5프레임 사용). West는 right를 반전.
- 정면·뒷모습은 맞을 때 몸이 비스듬히 돌아간다(템플릿 특성). 짧게 지나가므로 그대로 쓴다.

## 쓰러짐 (down, PixelLab Reactions "falling back death")
- down/up/right 각 7프레임, 10fps, 마지막 프레임 유지. 색은 테오 16색으로 맞춤.
- 쓰는 곳: 체력 0(게임 오버), 큰 공격에 넘어짐(→ 일어나기와 이어 붙임), 이야기 장면에서 쓰러짐.

## 일어나기 (get_up, PixelLab Getting Up)
- down/up/right 각 5프레임, 10fps. 앉은 자세에서 시작한다.
- 넘어짐(down) 마지막은 누운 자세라 바로 이으면 튄다. 이어 붙이는 순서: down 1~7 → (잠시 멈춤) → down 6, 5 (거꾸로 재생해 상체를 일으킴) → get_up 1~5 → idle.

## 올려베기 (attack_upswing, PixelLab Punching "surprise uppercut")
- down/up/right 각 7프레임, 14fps. 무기를 아래에서 위로 올려 벨 때. 손에는 아무것도 없음 → 게임에서 주먹 위치에 무기를 붙인다(무기 붙일 때 프레임별 손 위치 기록 예정).
- 내려베기(한손 공격)와 이어 2연타로 쓸 수 있다.

## 회피 (dodge, PixelLab custom "tactical combat roll")
- 6프레임, 15fps(약 0.4초). 2~5프레임 동안 무적.
- right: 원본 2~7프레임(몸을 낮춰 앞으로 몸을 던졌다가 일어섬).
- down/up: 원본은 웅크린 채 끝나서 2,4,6,7,5,3 순서로 재배열(몸을 말았다가 다시 일어섬).
- 게임에서 회피 중 테오를 앞으로 약 5px/프레임 이동.

## 뛰어넘기 (hop, PixelLab Jumping) — 9프레임, 12fps
- 탑다운이라 일반 점프는 없음. 쓰는 곳: 좁은 틈·낮은 장애물 뛰어넘기(이야기·지형 연출), 깜짝 놀람, 레벨 업·기쁨.
## 던지기 / 내려베기 (throw, PixelLab Throw Object) — 7프레임, 14fps
- 던지기: 4프레임에서 손에서 물건을 떼어 날려 보냄.
- 내려베기(한손 공격): 손에 무기를 붙여 끝까지 재생. 올려베기(attack_upswing)와 이어 2연타.

## 머리 위 내려치기 (attack_overhead, PixelLab custom) — 5프레임, 12fps
- 원본에 그려진 흰 칼날·궤적은 지웠다(가장 밝은 색 덩어리와 그 외곽선). 손 근처에 1~2픽셀 흔적이 남을 수 있으나 무기를 붙이면 가려진다.
- 공격 3종: throw(앞으로 휘두르기) · attack_upswing(올려베기) · attack_overhead(내려치기) → 3연타 가능.
