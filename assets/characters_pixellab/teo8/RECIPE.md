# 테오 동작 레시피 (갑옷 몸에서 똑같이 재현하기 위한 기록)

공통: PixelLab 8방향 테오(v3, Low Top-Down, 64px) / 방향 South, South-East, East, North-East, North / Colours = 테오 16색
처리: pack_tools/teo8_add.py (96×96, foot 48,79, 16색 맞춤, 파편 제거)

| 게임 이름 | PixelLab | 설정 | 처리 메모 |
| --- | --- | --- | --- |
| walk | Templates → Walking (v3) | 8프레임, Stride 1.25×, Arm swing 1.25× | |
| run | Templates → Running (v3) | 8프레임, 기본값 | |
| sprint | Templates → Full Sprinting (v3) | 8프레임 | |
| idle | Templates → Idle → Breathing (v3) | 8프레임(East 7) | |
| punch_right | Templates → Combat → Right Punch | 8프레임 | 찌르기. anchors_punch_right.json |
| punch_left | Templates → Combat → Left Punch | 8프레임 | 방패 치기 |
| kick_high | Templates → Combat → High Kick | 8프레임 | 밀쳐내기 |
| kick_sweep | Templates → Combat → Swoop Kick | 8프레임 | 4프레임(잔상) 제외 → 7프레임 |
| uppercut | Templates → Combat → Uppercut | 8프레임 | 올려베기. 잔상 프레임 제외(down 5 / down_right 3,4 / right 4 / up 4) → 6~8프레임 |
| punch_combo | Templates → Combat → Two Punch Combo | 16프레임 | 오른·왼 2연타(쌍단검, 난타). 잔상 없음 |

> 갑옷 몸(판금)도 이 표의 템플릿·설정을 그대로 반복한다. 판금 몸은 플레이 중 동작 + 판금 획득 이후 장의 장면 동작만.
| flip | Templates → Front Flip (BETA) | 6프레임 | 회피(구르기) 후보 |
| fall | Templates → Reactions → Falling Back Death | 7프레임 | 넘어짐·게임 오버, 마지막 프레임 유지 |
| get_up | Templates → Getting Up (BETA) | 5프레임 | 앉은 자세에서 시작. 발 높이는 마지막(선 자세) 기준. fall 1~7 → (멈춤) → fall 6,5 → get_up 1~5 |
| hurt | Templates → Reactions → Taking Punch | 6프레임 | 싸움 자세(왼발 앞)라 몸이 비스듬함. 파일 방향 그대로 사용 |
| idle_fight | Templates → Idle → Fight Stance Idle | 8프레임 | 전투 대기(적이 가까이 있을 때). 싸움 자세라 몸이 약간 비스듬함(정상) |
| drink | Templates → Drinking (BETA) | 6프레임 | 나무 컵이 함께 그려짐(그대로 사용). 먹기·마시기 공용, 머리 위에 아이템 아이콘 표시 |
| pickup | Templates → Picking Up (BETA) | 5프레임 | 바닥에 그려진 물건(떨어진 덩어리)은 자동 제거, 손에 든 작은 갈색 주머니는 그대로 |
| pull | Templates → Pull Object (pull heavy object) | 6프레임 | 물건을 바라보고 뒤로 걸음. 머리 위 땀 표시(떨어진 점)는 자동 제거 |
| push | Templates → Push Object (pushing) | 6프레임 | 몸을 앞으로 기울여 두 손으로 밈 |
| crouch | Templates → Crouching | 5프레임 | 웅크릴수록 발이 떠서 프레임마다 발을 땅(y=79)에 맞춤. 마지막 프레임 = 숨기·숨 참기·앉아 쉬기 |
| throw | Templates → Throw Object (Idle) | 7프레임 | 손에 돌이 그려짐(그대로). 놓는 순간 = 4번째 프레임(index 3)에 투사체 생성. 아래 방향 5번째 프레임은 살짝 번진 동작 프레임 |
| jump_run | Templates → Running Jump | 8프레임 | 기준선 = 가장 낮은 발(착지). 도약 높이가 작아서(약 5px) 게임에서 몸에 포물선 y오프셋을 더함 |
| jump_happy | Templates → Two-Footed Jump | 7프레임 | 기준선 = 가장 낮은 발. 전체 재생 = 기쁨(레벨 업·퀘스트 완료), 0~4프레임만 = 깜짝 놀람 |
| dodge | Templates → Front Flip (두 번째 생성) | 6프레임, 17fps | 회피(Space) 확정. 앞으로 한 바퀴. 기준선 = 첫 프레임. 이동 2.5m, 처음 0.25초 무적. 예전 flip은 예비로 남김 |
| prone | Custom: "heavy combat forward roll" (실제로는 엎드리기가 나옴) | 9프레임 | 팔로 받치고 고개 든 엎드림. 아래·아래대각은 원본이 다시 일어나서 7~9프레임을 6프레임으로 바꿈. 마지막 프레임 유지, 일어날 땐 거꾸로 재생 |
| dig | Custom: "digging the ground with a wooden shovel…" (프롬프트는 대화 기록) | 9프레임 | 삽은 그대로 둠. 튀는 흙덩이는 섬 제거로 지움(게임에서 흙 입자로 따로). 1~2프레임 = 삽 꺼내기(처음 한 번), 3~9프레임 반복 |
| block | Custom: "defensive guard stance, bracing against a hit…" | 9프레임 | 방패·무기 없이 왼팔을 앞으로 올린 막기 자세(5프레임부터). 방패는 왼손 기준점에 따로 붙임 |
| climb_up / climb_grab_right | Custom: "climbing up a vertical ladder" (East로 만듦) | 10 / 5프레임 | 원본 6~9프레임(뒷모습, 한쪽 발만 올림)을 좌우 반전해 이어 붙여 양발 번갈아 오르는 반복을 만듦(6,7,8,9,8 + 반전 6,7,8,9,8). 1~5프레임 = 옆에서 사다리 쪽으로 돌아 잡기 |
| pray | Custom: "kneeling down to pray quietly…" | 9프레임 | 무릎 꿇고 손 모아 고개 숙임. 마지막 프레임 유지, 일어날 땐 거꾸로 |
| block (서쪽) | 같은 Custom 프롬프트로 West, South-West, North-West 따로 생성 (반전 안 함, 왼손 방패가 맞게) | 9프레임 | 2026-12-04 |
| throw (서쪽) | Throw Object (Idle)로 West, South-West, North-West 따로 생성 | 7프레임 | 기준선 = 가장 낮은 발(남서 1프레임이 살짝 떠 있어서). 5프레임은 동쪽처럼 살짝 번진 동작 프레임 |
| block (북서·북동) | 북서를 Custom 막기 프롬프트로 다시 생성, 북동은 그 북서를 좌우 반전 | 9프레임 | 2026-12-04 |
| block (북) | 북쪽을 Custom 막기 프롬프트로 다시 생성 후 좌우 반전 (왼팔이 올라가게) | 9프레임 | 2026-12-04 |
