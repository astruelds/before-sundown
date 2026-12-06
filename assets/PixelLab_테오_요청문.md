# PixelLab 테오 애니메이션 요청문 v1

PixelLab은 영어 설명을 더 잘 알아듣기 때문에 **입력 칸에 넣는 문장은 영어**로 썼고, 설명은 한국어로 달았다.
메뉴 이름과 선택지는 PixelLab 화면에 실제로 있는 것에 맞춰 고르면 된다. 없는 항목은 건너뛴다.

---

## 1단계: 캐릭터 만들기 (Create Character)

**첨부(참조 이미지):** `theo_64.png` — 이 그림의 테오와 똑같아야 한다. 참조 이미지를 넣는 칸이 있으면 꼭 넣는다.

**설정** (화면에 있는 것만)

| 항목 | 고를 값 | 이유 |
| --- | --- | --- |
| 크기 (size / canvas) | 64×64 | 배경과 맞춘 크기 |
| 방향 수 (directions) | 4 | 정면·뒷모습·옆(왼쪽은 오른쪽을 뒤집어 씀) |
| 시점 (view / camera) | high top-down 또는 low top-down 중 위에서 비스듬히 보는 쪽 | 3/4 탑다운 |
| 외곽선 (outline) | single color black outline 또는 selective outline | theo_64처럼 1픽셀 어두운 외곽선 |
| 명암 (shading) | medium shading | 왼쪽 위에서 오는 빛 |
| 디테일 (detail) | medium detail | 2배로 키워 볼 그림 |

**설명 칸에 붙여 넣을 문장**

```
16-year-old peasant farm boy, chibi proportions about 3 heads tall, messy dark brown hair, brown eyes, determined face, beige linen tunic, brown leather belt with buckle, dark brown trousers, brown boots, empty hands, medieval fantasy, 16-bit pixel art, top-down RPG character, 1px dark brown outline, light from top-left, no weapon, no shadow on the ground
```

**확인:** 만들어진 4방향 그림이 `theo_64.png`와 같은 인물로 보이는지 본다. 머리 모양이나 옷 색이 다르면 다시 생성하거나, 참조 이미지를 더 강하게 따르는 옵션(있다면)을 켠다. **여기서 마음에 드는 테오가 나와야 다음 단계로 간다.**

---

## 2단계: 애니메이션 (Animate)

시험은 **걷기 하나**만 먼저 한다. 결과를 보고 괜찮으면 나머지를 만든다.
뼈대(skeleton) 방식과 글(text) 방식 중 고를 수 있으면, 걷기·달리기는 **뼈대 방식의 기본 동작(template)**을 먼저 시도한다. 기본 동작이 없거나 마음에 안 들면 글 방식에 아래 문장을 넣는다.

**프레임 수:** 걷기·달리기 6프레임(없으면 8), 대기 4, 공격 4~6.

### 시험: 걷기
```
walking cycle, relaxed natural walk, legs clearly alternate left and right, near leg in front then far leg in front, arms swing opposite to legs, slight 1px body bob, head stays the same shape
```

### 결과가 좋으면 이어서

**달리기**
```
running cycle, body leans slightly forward, legs alternate with a moment where both feet leave the ground, arms pump strongly, small 2px bounce, same character
```

**대기 (숨 쉬기)**
```
idle breathing, standing still, shoulders rise and fall by 1 pixel, very subtle, no other movement
```

**공격 (한손 휘두르기)** — 손에는 아무것도 없이, 무기는 게임에서 붙인다
```
one-handed overhead swing attack with empty right hand, big wind-up with arm raised behind the head, fast downward swing across the body, follow-through low on the opposite side, then return to idle, strong readable poses
```

**양손 공격**
```
heavy two-handed overhead swing with empty hands, long wind-up raising both arms high, powerful downward strike, body leans forward, slow recovery
```

**구르기**
```
dodge roll forward, curls into a ball and rolls, quickly stands up, same character
```

**맞음 / 쓰러짐**
```
hurt reaction, small flinch backward
```
```
falls down to the ground and lies still
```

**웅크리기 (숨기)**
```
crouching down low and hiding, holding still, hand covering mouth
```

**등불 들고 걷기** — 손에 든 물건은 그리지 않음
```
walking cycle while holding one arm forward at chest height as if carrying a lantern, empty hand, other arm swings, legs alternate
```

---

## 3단계: 내보내기 (Export)

- **형식:** PNG 시트(sprite sheet) 또는 프레임별 PNG. 배경 투명.
- **확대하지 않은 원래 크기(1배)**로 내보낸다. 2배 확대는 게임에서 한다.
- 받은 파일은 이름을 바꾸지 말고 그대로 저에게 보내 주세요. 이름 정리와 Godot용 변환, v0.2와의 비교는 제가 합니다.

---

## 가입 전에 확인할 것

- 64×64 캐릭터와 4방향 애니메이션을 지원하는 요금제인지
- 만든 그림을 **판매용 게임에 써도 되는지** (상업 이용 조건)
- 참조 이미지(`theo_64.png`)를 넣을 수 있는지

---

## 2차: 나머지 동작 (걷기 시험 통과 후)

같은 캐릭터(https://www.pixellab.ai/create-character/7f2aa3cf-5e6a-4545-a548-ef67879b2bac)에서 이어서 만든다. 새 캐릭터를 만들지 않는다.

**공통 설정**
- 색: Your colours에 원본 16색(teo_original_palette.hex) 지정 — 1차와 같게.
- 방향: south, north, east (west는 게임에서 east를 뒤집으므로 만들지 않음).
- 템플릿이 있으면 Skeleton v3 템플릿, 없으면 글 방식(1차 문서의 영어 문장).

**걷기 보완 — 다시 생성**
- Walking 템플릿, 6프레임, **Stride 1.3×, Arm swing 1.3×** (1차는 1×라 보폭과 팔 흔들림이 작음).
- east를 다시 만들고, south·north도 같은 설정으로.

**만들 동작과 순서**
| 순서 | 동작 | 프레임 | 방법 |
| --- | --- | --- | --- |
| 1 | 걷기 (보완) | 6 | Walking 템플릿, Stride·Arm swing 1.3× |
| 2 | 달리기 | 6 | Running 템플릿 |
| 3 | 대기 숨쉬기 | 4 | Breathing/Idle 템플릿 |
| 4 | 한손 공격 | 4~6 | 글 방식: 1차 문서 "공격 (한손 휘두르기)" 문장 |
| 5 | 양손 공격 | 5~6 | 글 방식: "양손 공격" 문장 |
| 6 | 구르기 | 5~6 | Roll 템플릿 또는 글 방식 |
| 7 | 맞음 / 쓰러짐 | 2~3 / 3~4 | 템플릿 또는 글 방식 |
| 8 | 웅크리기 | 2 | 글 방식 |
| 9 | 등불 들고 걷기 | 6 | 글 방식 |

**한 번에 하나씩:** 동작 하나를 세 방향으로 만들면 내려받아 보내 주고, 확인 후 다음 동작으로. 생성 횟수가 차감되므로 요금제 한도를 확인하면서 진행.
**내보내기:** 1차와 같이 원래 크기 ZIP 그대로.
