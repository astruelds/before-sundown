# PixelLab — 테오 8방향 만들기

## 원칙

- 게임에서 쓰는 방향은 8개지만 **새로 만드는 방향은 5개**: South, South-East, East, North-East, North.
  왼쪽 세 방향(South-West, West, North-West)은 오른쪽을 뒤집어 쓴다.
- **(변경) 생성 횟수가 충분하므로(월 2,000회) 새 8방향 캐릭터에서 모든 동작을 5방향 전부 새로 만든다.** 방향마다 같은 캐릭터에서 나와야 몸 크기·색·얼굴이 완전히 맞는다.
- 기존 4방향 결과는 비교용으로만 남겨 둔다.

---

## 1단계: 8방향 테오 캐릭터 만들기

1. Create Character → **Create from Reference**
2. South에 `01_theo_reference_south.png` 업로드
3. Humanoid / v3 / **Low Top-Down** / 64×64 / **8 directions**
4. 설명:
```
Teo, a 16-year-old peasant farm boy. Match the uploaded 64x64 pixel sprite exactly: same messy dark brown hair silhouette, brown eyes, face, chibi proportions, beige linen tunic, brown leather belt with buckle, dark brown trousers and brown boots. Preserve the existing colors, 1-pixel dark brown outline and original body size. Medieval fantasy 16-bit pixel art, low top-down three-quarter RPG view, light from top-left. Empty hands. No weapon, shield, lantern, ground shadow, motion trail, text or new accessories. Keep the original south-facing sprite unchanged.
```
5. Colours → Paste hex colours:
```
#000000 #020000 #030101 #080404 #1b0e0e #251514 #37221f #432925 #4a2e27 #563a33 #6c4234 #905f4b #c09875 #ead0af #ecc6a0 #faba8e
```
6. 만든 뒤 **8방향 기본 그림을 내려받아 보낸다.** → 기존 테오와 비교한 뒤 2단계 진행.

---

## 2단계: 모든 동작을 5방향으로 (South, South-East, East, North-East, North)

모든 동작 공통: Colours는 위 16색. 방향 막대를 South → South-East → East → North-East → North로 바꿔 가며 한 번씩.

| 순서 | 동작 | 방법 | 프레임 | 설정·문장 |
| --- | --- | --- | --- | --- |
| 1 | 걷기 | Templates → Walking | 6 | Stride 1.25×, Arm swing 1.25× |
| 2 | 달리기 | Templates → Running | 6 | 기존과 같은 설정 |
| 3 | 숨 쉬기 | Templates → Idle (Breathing) | 4 | 기본 |
| 4 | 회피 | Custom | 6 | 아래 ①문장 |
| 5 | 앞으로 휘두르기 | Templates → Throw Object | 기본 | 기본 |
| 6 | 올려베기 | Templates → Punching → Surprise Uppercut | 기본 | 기본 |
| 7 | 내려치기 | Custom | 4 | 아래 ②문장 (칼이 그려져도 그대로 보내기 — 지울 수 있음) |
| 8 | 맞음 | Templates → Reactions → Taking Punch | 기본 | 기본 |
| 9 | 넘어짐 | Templates → Reactions → Falling Back Death | 기본 | 기본 |
| 10 | 일어나기 | Templates → Getting Up | 기본 | 기본 |
| 11 | 웅크리기 | Templates → Crouching | 기본 | 기본 |
| 12 | 뛰어넘기 | Templates → Jumping | 기본 | 기본 |

① 회피:
```
tactical combat roll forward, crouches low, dives forward and tucks, then rises back to standing, empty hands, no objects, no effects, same character and colors
```
(기존 회피 GIF 이름이 "custom-tactical_combat_roll_forward"였으므로 그때 쓴 문장이 있으면 그대로 쓰는 게 가장 좋다.)

② 내려치기:
```
one-handed overhead swing with the right arm, 1: arm raised high behind the head, 2: fast downward swing with a step forward, 3: arm ends low in front, 4: returns toward standing, no effects, same character and colors
```

**생성 횟수가 모자라면** 1~3(이동) → 4~7(전투) → 8~12 순서로 만든다.

---

## 3단계: 앞으로 새로 만드는 동작은 5방향

줍기, 마시기, 밀기·당기기, 등불 걷기, 양손 공격, 막기 등 아직 안 만든 동작은 처음부터 **South, South-East, East, North-East, North** 5방향으로 만든다.

---

## 보낼 때

GIF 그대로, 파일 이름 바꾸지 않기. 파일 이름에 방향(south-east 등)이 들어가야 정리할 수 있다.
