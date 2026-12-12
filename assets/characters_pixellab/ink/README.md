# 잉크 (Ink, 검은 고양이) — 2026-12-05
- PixelLab: Style Character = 발리, template cat, 64px, 8방향, low top-down, 테오 16색. 프롬프트는 large/pixellab/metadata.json
- **크기: 키 24px (테오의 약 0.4, 발리의 약 0.8배)**. 원본을 0.45배로 줄임 (64→29, 88→40 캔버스). `pack_tools/shrink_sprite.py` (원본 색으로 다시 칠하고 바깥 윤곽 1px)
- `pixellab/` = 줄인 그림 (게임용), `large/` = 원본 큰 그림과 받은 zip (보관)
- 그림자: ../shadow/shadow_ink.png (남·북), shadow_ink_side.png (동·서)
- 동작 (동·남동·남·북동·북, 서쪽 계열은 반전): Idle 대기, Walking 걷기, Running 달리기, Full_Sprint 전력 질주, Jump 점프, Sitting 앉기 (북쪽이 두 벌: north-1d1654ad, north-43181527), Standing_from_Belly 엎드렸다 일어나기 (거꾸로 = 엎드리기), Yawning 하품, Licking 핥기, Angry 화내기, crouching_..._swip 앞발 휘두르기 (10장 나무 위에서 늑대 겁주기), crouched_trembling 웅크려 떨기 (2026-12-07, 10장 나무 위. 들어가기 → 떨기 반복 → 들어가기 거꾸로, `loop.json`. 북쪽은 4번 프레임부터 등에 얼굴이 생겨 0~3만 씀. 넣는 도구 `tools/art_pipeline/ink_add_anim.py`)
- 잉크는 싸우지 않는다. 화내기·앞발 휘두르기는 10장 사건 연출용
- **눈 (2026-12-05 확정)**: 줄이면 눈이 사라져서 원본의 금빛 눈 위치를 찾아 다시 찍음 (`pack_tools/ink_eyes.py 0.45`, shrink_sprite.py 다음에 실행). 정면 쪽 눈 = 가로 3 x 세로 2 (양옆 금색 #e0c070, 가운데 세로 동공 #1b0e0e), 옆 쪽 눈 = 세로 2px (위 금색, 아래 진한 호박 #9a6a2e). 밝은 노랑은 쓰지 않음 (눈이 번쩍여 무서워 보임)
- **남쪽(정면) 눈 (2026-12-05 확정, 사용자 참고 그림 확대본 그대로)**: 모든 남쪽 프레임 72장. 두 눈 좌우 대칭, 눈 사이 3px. 칸 = 바깥/가운데/안쪽 (오른눈 반전): 바깥 = 눈꺼풀·주황 #cc964c·연노랑 #f0d68a, 가운데 = 눈꺼풀·녹색 동공 #3e523a·진한 녹색 #283828, 안쪽(1px 아래) = 눈꺼풀·주황·연노랑. 날카로운 밝은 테두리 없이 부드럽게. 순서: shrink_sprite.py → ink_eyes.py 0.45 → ink_eyes_south.py
