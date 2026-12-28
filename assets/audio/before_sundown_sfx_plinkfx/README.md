# 해 지기 전에 — plinkfx 효과음 정리본

plinkfx 274개 중 이 게임에 쓸 만한 137개를 골라 게임용 이름(sfx_분류_이름.wav)으로 바꿨다. 원본 파일 내용은 그대로다(48kHz, 16bit, 모노 WAV).

## 판정 (sfx_list.csv의 "판정" 열)
- 사용 (44): UI·알림·획득처럼 합성음이어도 어울리는 소리. 그대로 쓴다.
- 임시 (58): 발소리·타격·망자·문처럼 원래는 녹음한 실제 소리가 맞는 것. 개발과 시험용으로 먼저 쓰고, 나중에 Sonniss 번들 등 녹음 효과음으로 바꾼다.
- 후보 (35): 이름만 보고 골랐다. 직접 들어 보고 분위기에 맞으면 쓰고, 아니면 뺀다.
※ 판정은 파일 이름과 용도로 정한 것이고 실제로 들어 본 것이 아니다.

## 폴더
ui / jingle / alert / pickup / growth / object / footstep / combat / creature / horror / magic / work / ambient

## 뺀 것 (skipped.txt, 137개)
카드·카지노, 공상과학, 자동차, 퍼즐, 총·레이저, 만화식 점프 등 중세 판타지와 맞지 않는 소리.

## Godot 적용
- 효과음은 WAV 그대로 가져온다. 반복 재생할 소리(sfx_amb_rain, sfx_amb_wind, sfx_fire_crackle, sfx_dread_drone)는 Import 탭에서 Loop를 켠다.
- 발소리처럼 자주 나는 소리는 재생할 때마다 높낮이(pitch_scale)를 0.9~1.1 사이로 조금씩 바꾸면 반복 느낌이 줄어든다.

## 라이선스 (2026-12-28 확인)
github.com/maximilianfeix/plinkfx 저장소를 직접 확인했다.
- **소리**(소리 정의와 만들어진 음원): **CC0 1.0** — `LICENSE-SOUNDS`. 상업적 사용 가능, 크레딧 필요 없음.
- 엔진·도구 코드: MIT — `LICENSE`. 이 게임은 소리 파일만 쓰므로 해당 없음.
파일마다의 기록은 license_log.csv.
