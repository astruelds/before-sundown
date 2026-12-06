# PixelLab 직접 작업 안내 — 테오 남은 동작

pixellab.ai에서 혼자 따라 하면 되는 순서다. 영어 문장은 그대로 복사해서 붙인다.
**한 동작 = 한 방향씩** 만든다. 한 번 만들고 마음에 안 들어도 바로 다시 만들지 말고, 내려받아서 보내 주면 판단해 준다.

---

## 지금까지 합격한 것 (다시 만들지 않음)

- 숨 쉬기: 정면·뒷모습·오른쪽
- 걷기: 정면·뒷모습·오른쪽
- 달리기: 정면·뒷모습·오른쪽
- 회피(빠르게 피하기): 오른쪽

---

## 0. 준비

1. pixellab.ai에 로그인한다.
2. 테오 캐릭터 페이지를 연다.
   https://www.pixellab.ai/create-character/7f2aa3cf-5e6a-4545-a548-ef67879b2bac
   (안 열리면 내 캐릭터 목록에서 "Teo, a 16-year-old peasant farm boy")
3. 화면에서 남은 생성 횟수를 확인한다.
4. `pixellab_upload` 폴더를 열어 둔다. 방향별 참조 그림:
   - 정면(South): `01_theo_reference_south.png`
   - 뒷모습(North): `02_theo_north.png`
   - 오른쪽(East): `03_theo_east.png`
   - 왼쪽(West): `07_theo_west.png`

---

## 1. 동작 하나를 만드는 방법 (모든 동작 공통)

1. 테오 캐릭터 페이지에서 **애니메이션 추가**를 누른다.
2. 템플릿(Templates)이 아니라 **글로 만들기(Custom / Animate with text)**를 고른다.
   (Manus가 만든 파일 이름이 "Idle_custom-..."였으니 custom 쪽이다.)
3. **방향**을 하나 고른다. (South, North, East, West 중 이번에 만들 것)
4. **프레임 수**를 넣는다. (아래 표의 숫자, 짝수만 됨)
5. **동작 설명 칸**에 아래의 영어 문장을 그대로 붙인다.
6. 다음 설정이 보이면 이렇게:
   - Remove Background(배경 제거): **켬**
   - 색(Your colours / Palette): 테오 16색. 이미 들어 있으면 그대로. 비어 있으면 아래 코드를 붙이거나 `05_teo_palette_16_1x.png`를 올린다.
     ```
     #000000,#020000,#030101,#080404,#1b0e0e,#251514,#37221f,#432925,#4a2e27,#563a33,#6c4234,#905f4b,#c09875,#ead0af,#ecc6a0,#faba8e
     ```
   - 참조 그림(Reference image)을 올리라고 하면: 그 방향의 그림(위 0번의 목록)
7. 생성 버튼 옆에 표시된 **비용**을 확인하고 생성한다.
8. 결과를 재생해 보고, 아래 "합격 기준"으로 대충 판단만 해 둔다. **다시 만들지 않는다.**
9. 다음 방향·동작으로 넘어간다.

---

## 2. 만들 순서

### ① 회피 — 정면·뒷모습 (오른쪽은 이미 합격)

| 방향 | 프레임 | 참조 |
| --- | --- | --- |
| South | 6 | 01 |
| North | 6 | 02 |

문장:
```
quick evasive dash, crouches low and lunges forward in a fast low sidestep, body leaning forward, then recovers to standing, empty hands, no objects, same character and colors
```
합격 기준: 몸을 낮췄다가 앞으로 박차고 나갔다가 다시 선다. 물건이 생기거나 몸이 깨지면 불합격.

---

### ② 한손 공격 — 네 방향

| 방향 | 프레임 | 참조 |
| --- | --- | --- |
| East | 4 | 03 |
| South | 4 | 01 |
| North | 4 | 02 |

※ West는 만들지 않는다. PixelLab의 West는 East를 뒤집은 것과 같아서, 따로 만들어도 결과가 같다(옆모습은 항상 화면 쪽 팔로 휘두름). 게임에서 East를 뒤집어 쓴다.
※ 글 방식으로 휘두르는 동작을 만들면 무기가 그려지는 경우가 많다. 무기가 보이면 멈추고 보내 주세요(뼈대 방식으로 바꿀 예정).

**East부터** 만들고 결과를 본 다음 나머지 세 방향을 만든다(East에서 칼이 그려지면 나머지도 그럴 가능성이 높으므로, 그때는 멈추고 보내 주세요).

문장:
```
one-handed overhead swing with the right arm, bare empty hand with no weapon, 1: right arm raised high behind the head and body twisted back, 2: arm swings fast down across the body with a step forward, 3: arm ends low on the opposite side, 4: returns toward standing, only the arm and body move, no weapon, no blade, no slash trail, no white arc, no sparkles, no effects, no objects, same character and colors
```
합격 기준:
- 오른팔이 머리 뒤로 크게 올라갔다가 몸 반대쪽 아래로 내려온다.
- **칼, 흰 궤적, 반짝임이 하나도 없어야** 한다(게임에서 칼을 따로 붙이기 때문).

---

### ③ 맞음 — 세 방향

| 방향 | 프레임 | 참조 |
| --- | --- | --- |
| East / South / North | 4 | 03 / 01 / 02 |

문장:
```
hurt reaction, flinches backward with the head snapping back and shoulders hunched, then recovers to standing, no objects, no effects, same character and colors
```
합격 기준: 뒤로 움찔했다가 돌아온다. 피나 별 같은 효과가 생기면 불합격.

---

### ④ 쓰러짐 — 세 방향

| 방향 | 프레임 | 참조 |
| --- | --- | --- |
| East / South / North | 6 | 03 / 01 / 02 |

문장:
```
collapses from exhaustion, knees buckle, falls to the ground and ends lying still on the ground, no objects, no effects, same character and colors
```
합격 기준: 무릎이 꺾이며 쓰러지고 마지막 프레임에 누워 있다. 몸을 편 채 통째로 기울어지기만 하면 불합격.

---

### ⑤ 웅크리기(숨기) — 세 방향

| 방향 | 프레임 | 참조 |
| --- | --- | --- |
| East / South / North | 4 | 03 / 01 / 02 |

문장:
```
crouches down low to hide, knees bent, back hunched, one hand covering the mouth, holds still in the crouched pose, no objects, same character and colors
```
합격 기준: 낮게 쪼그리고 한 손으로 입을 가린 채 멈춘다. 마지막 프레임을 숨어 있는 자세로 계속 쓴다.

---

### ⑥ 양손 공격 — 네 방향 (횟수가 남으면)

| 방향 | 프레임 | 참조 |
| --- | --- | --- |
| East / South / North | 6 | 03 / 01 / 02 |

문장:
```
heavy two-handed overhead strike with bare empty hands clasped together, 1-2: long wind-up raising both arms high above the head and leaning back, 3-4: powerful downward strike with the body leaning forward and a step forward, 5-6: slow recovery to standing, no weapon, no blade, no slash trail, no effects, no objects, same character and colors
```
합격 기준: 두 손을 모아 머리 위로 높이 들었다가 힘차게 내려친다. 칼·궤적·효과 없음.

---

### ⑦ 등불 들고 걷기 — 세 방향 (횟수가 남으면)

| 방향 | 프레임 | 참조 |
| --- | --- | --- |
| East / South / North | 6 | 03 / 01 / 02 |

문장:
```
walking cycle with the left arm held forward and bent at chest height, hand closed as a loose fist, nothing in the hand, right arm swings normally, legs clearly alternate, no objects, same character and colors
```
합격 기준: 걸으면서 왼팔만 가슴 앞에 들고 있다. **손에 등불이 그려지면 불합격**(게임에서 따로 붙임).

---

## 3. 내려받기

1. 동작 몇 개를 만들면 캐릭터 페이지에서 **Export → ZIP**으로 내려받는다(GIF 말고 ZIP).
2. 파일 이름은 바꾸지 않는다.
3. ZIP을 그대로 보내 준다. 방향별 합격·불합격 판정, 게임용 정리(96×96, 이름 붙이기, 색 확인)는 내가 한다.
4. 불합격 판정이 나온 방향만, 내가 알려 주는 고친 문장으로 다시 만든다.

## 4. 생성 횟수가 모자랄 때 우선순위

한손 공격 > 회피 > 맞음 > 쓰러짐 > 웅크리기 > 양손 공격 > 등불 걷기
(뒤쪽 동작은 다음 달로 미뤄도 1부 데모 시험에는 지장이 적다)
