# PixelLab에서 직접 작업하기 — 테오 동작 2차

pixellab.ai에 로그인해서 바로 따라 하면 되는 안내다. 입력 칸에 넣는 문장은 영어, 설명은 한국어.
메뉴 이름이 조금 달라도 같은 뜻의 항목을 고르면 된다.

## 0. 시작 전에

1. **이미 만든 테오 캐릭터를 연다.** 새로 만들지 않는다(새로 만들면 생김새가 달라짐).
   주소: https://www.pixellab.ai/create-character/7f2aa3cf-5e6a-4545-a548-ef67879b2bac
   열리지 않으면 내 캐릭터 목록에서 "Teo, a 16-year-old peasant farm boy"를 찾는다.
2. **남은 생성 횟수를 확인한다.** 동작 하나 × 3방향 ≈ 9회. 남은 횟수가 9회보다 적으면 그 동작은 east(오른쪽) 하나만 만든다.
3. **방향은 South(정면), North(뒷모습), East(오른쪽) 세 개.** West는 보통 만들지 않는다(게임에서 East를 뒤집음).
   (공격도 West는 만들지 않는다. PixelLab의 West는 East를 뒤집은 것과 같은 결과가 나옴.)

## 1. 모든 동작에 공통으로 넣을 설정

| 항목 | 값 |
| --- | --- |
| 색 (Your colours / Palette) | 원본 테오 16색. 아래 색 코드를 붙여 넣거나, `05_teo_palette_16_1x.png` 또는 `04_teo_palette_16.hex` 파일을 올린다. |
| 프레임 | 동작별 표 참고 |
| 템플릿 버전 | Skeleton v3 (걷기와 같게) |

**색 코드 (붙여 넣기용)**
```
#000000,#020000,#030101,#080404,#1b0e0e,#251514,#37221f,#432925,#4a2e27,#563a33,#6c4234,#905f4b,#c09875,#ead0af,#ecc6a0,#faba8e
```

**참조 그림이 필요하다고 하면 올릴 파일**
- 정면: `01_theo_reference_south.png` (원본 테오)
- 뒷모습: `02_theo_north.png`, 오른쪽: `03_theo_east.png`, 왼쪽: `07_theo_west.png` (PixelLab이 만든 방향 그림)

## 2. 만들 동작 (위에서부터 순서대로)

### ① 달리기 — 가장 먼저
- 방법: **Templates → Running** (없으면 Animate with text)
- 프레임: 6 / 방향: South, North, East
- 설정이 있으면: Stride 1× (기본값), Arm swing 1.25×. 달리기 템플릿은 원래 보폭이 크므로 보폭은 올리지 않는다.
- 먼저 East 하나만 만들어 확인 → 괜찮으면 South·North. 다리가 짧아 보이면 그때 Stride 1.25×로.
- 글 방식일 때 넣을 문장:
```
running cycle, body leans slightly forward, legs clearly alternate, a moment where both feet leave the ground, arms pump strongly opposite to the legs, small 2 pixel bounce, empty hands, same character and colors
```

### ② 한손 공격 — 두 번째
- 방법: Templates에 칼 휘두르기(slash, sword swing, attack 등)가 있으면 그것. 없으면 **Animate with text**.
- 프레임: 4 (4가 없으면 6) / 방향: South, North, East
- 넣을 문장:
```
one-handed overhead slash attack with the right hand, empty hand (weapon is added later in game), 1: big wind-up with the arm raised high behind the head and body twisted back, 2: fast downward swing across the body with a step forward, 3: follow-through with the arm low on the opposite side, 4: return toward the standing pose, strong readable poses, same character and colors
```
- West 확인: 왼쪽을 보고 있으면 오른손이 화면 쪽(몸 앞에 보이는 손)이다. 이 손으로 휘두르는지 확인. East에서는 반대로 오른손이 몸 뒤쪽(먼 손)이다. West에서 몸 뒤쪽 손으로 휘두르면 다시 생성.
- 확인: 팔이 머리 뒤로 크게 올라갔다가 몸 반대쪽 아래까지 내려오는지. 주먹 지르기처럼 보이면 다시 생성한다.

### ③ 숨 쉬기(대기) — 세 번째
- 방법: **Templates → Breathing / Idle** (없으면 Animate with text)
- 프레임: 4 / 방향: South, North, East
- 넣을 문장:
```
idle breathing, standing still in place, shoulders and head move down by 1 pixel and back, very subtle, arms relaxed, no other movement, same character and colors
```

### ④ 횟수가 남으면 (이 순서로)
| 동작 | 프레임 | 넣을 문장 |
| --- | --- | --- |
| 구르기 | 6 | `dodge roll, tumbles forward on the ground in a fast somersault, body curls up with knees to chest and head tucked, rolls over once, then springs back up to standing, empty hands, no objects, same character and colors` ("ball"이라는 단어를 쓰면 공을 든 그림이 나옴. East 하나로 먼저 시험, 실패하면 아래 회피 동작으로) |
| 회피 (구르기 대안) | 6 | `quick evasive dash, crouches low and lunges forward in a fast low sidestep, body leaning forward, then recovers to standing, empty hands, no objects, same character and colors` |
| 맞음 | 3 | `hurt reaction, flinches backward with head tilted, then recovers, same character and colors` |
| 쓰러짐 | 4 | `collapses and falls to the ground, lies still at the end, same character and colors` |
| 웅크리기 | 4 (짝수만 가능, 최소 4) | `crouching low to hide, knees bent, one hand covering the mouth, holding still, same character and colors` |
| 양손 공격 | 6 | `heavy two-handed overhead swing with empty hands, long wind-up raising both arms high, powerful downward strike with the body leaning forward, slow recovery, same character and colors` |
| 등불 들고 걷기 | 6 | `walking cycle with the left arm held forward and bent at chest height, hand closed as a loose fist, nothing in the hand, right arm swings normally, legs clearly alternate, no objects, same character and colors` |

## 3. 내보내기

- 동작 하나를 세 방향으로 다 만들면 **Export → ZIP(원래 크기)** 로 내려받는다.
- 파일 이름은 바꾸지 말고 그대로 보내 주세요. 64×64로 자르기, 이름 정리, 게임 화면 확인은 제가 합니다.
- 한 번에 여러 동작을 받아도 된다(ZIP 안에 동작별 폴더로 나뉨).

## 4. 결과를 보고 다시 생성할지 판단

- 얼굴·머리·옷 색이 걷기와 다르면 → 다시 생성
- 다리나 팔이 깨지거나 몸에서 떨어져 보이면 → 다시 생성
- 공격이 공격처럼 안 보이면(팔을 조금만 내밂) → 문장 그대로 다시 생성, 그래도 안 되면 그대로 보내 주세요(제가 판단)
- 다시 생성도 횟수가 차감되므로, 애매하면 일단 보내 주세요.
