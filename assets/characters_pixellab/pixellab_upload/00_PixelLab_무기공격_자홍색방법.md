# PixelLab 무기 공격 — 자홍색 무기 방법

## 아이디어

AI는 휘두르는 동작을 만들면 무기를 꼭 그려 넣는다. 그렇다면 **일부러 무기를 그리게 하되, 무기를 테오에게 없는 색(밝은 자홍색 #FF00FF)으로 칠하게** 한다.
그러면 내가 자홍색 픽셀만 골라 지워서 **손만 남은 공격 동작**을 만들 수 있다. 지운 무기의 위치와 각도도 프레임마다 자동으로 계산되므로, 게임에서 칼·낫·도끼를 그 자리에 정확히 붙일 수 있다.
(영화의 초록색 크로마키와 같은 방법이다.)

---

## 설정 (매번 확인)

| 항목 | 값 |
| --- | --- |
| 방법 | 테오 캐릭터 페이지 → 애니메이션 추가 → 글로 만들기(custom) |
| 방향 | **East 하나만 먼저** |
| 프레임 | **4** (한손), **6** (양손) — 9 같은 큰 수 금지 |
| 배경 제거 | 켬 |
| 색 (Your colours) | **테오 16색 + 자홍색 1개 = 17색** (아래 코드를 그대로 붙임) |
| 참조 그림 | East `03_theo_east.png` / South `01` / North `02` |

**색 코드 (17색)**
```
#000000,#020000,#030101,#080404,#1b0e0e,#251514,#37221f,#432925,#4a2e27,#563a33,#6c4234,#905f4b,#c09875,#ead0af,#ecc6a0,#faba8e,#ff00ff
```
※ 색 칸이 파일만 받으면 `08_teo_palette_17_magenta.png`를 올린다.

---

## ① 한손 무기 공격 · 4프레임

```
one-handed sword overhead slash, the sword is a plain straight blade painted solid bright magenta #ff00ff with no outline and no shading, 1: sword raised high behind the head, 2: fast downward slash with a step forward, 3: sword ends low in front on the opposite side, 4: returns toward standing, no slash trail, no motion lines, no effects, same character and colors
```

## ② 양손 무기 공격 · 6프레임 (①이 성공한 뒤)

```
two-handed heavy overhead chop with a big sword held in both hands, the sword is a plain straight blade painted solid bright magenta #ff00ff with no outline and no shading, 1-2: long wind-up raising the sword high above the head, 3-4: powerful downward chop with a step forward, 5-6: slow recovery to standing, no slash trail, no motion lines, no effects, same character and colors
```

## ③ (선택) 막기 · 4프레임 — 방패도 같은 방법

```
raises a round shield in front of the body to block, the shield is a plain round disc painted solid bright magenta #ff00ff with no outline and no shading, braces with knees bent, holds the blocking pose, no effects, same character and colors
```

---

## 합격 기준

- 무기가 **자홍색 한 가지 색**으로 칠해져 있음 (갈색·회색 무기면 불합격)
- 팔이 크게 움직임: 머리 뒤로 들어 올림 → 앞으로 내리침 → 반대쪽 아래
- 흰 궤적, 반짝임, 선 효과 없음
- 테오의 얼굴·옷 색이 그대로

**East가 합격하면** 같은 문장으로 South, North를 만든다.
**무기가 자홍색이 아니면** 다시 만들지 말고 그대로 보내 주세요. 갈색 무기라도 내가 지울 수 있는지 먼저 확인해 본다.

## 보낼 때

GIF 그대로 보내도 된다(파일 이름 바꾸지 않기). 내가 할 일:
1. 자홍색 픽셀을 지워서 손만 남은 공격 동작 만들기
2. 지운 무기의 위치·각도를 프레임마다 기록 (게임에서 무기를 붙이는 기준)
3. 칼·낫을 실제로 붙여 본 미리보기 GIF로 확인


---

## 추가: 방패와 무기를 함께 들 때 (두 색 방법)

무기는 자홍색 #FF00FF, 방패는 하늘색 #00FFFF. 색 설정은 18색:
```
#000000,#020000,#030101,#080404,#1b0e0e,#251514,#37221f,#432925,#4a2e27,#563a33,#6c4234,#905f4b,#c09875,#ead0af,#ecc6a0,#faba8e,#ff00ff,#00ffff
```
파일로 올릴 때는 `09_teo_palette_18_magenta_cyan.png`.

### 한손 공격 (방패 들고) · East 먼저 · 4프레임
```
sword and shield attack, holds a round shield in the left hand and a sword in the right hand, the sword is a plain straight blade painted solid bright magenta #ff00ff, the shield is a plain round disc painted solid bright cyan #00ffff, both with no outline and no shading, 1: sword raised high behind the head while the shield stays in front of the chest, 2: fast downward slash with a step forward, 3: sword ends low in front on the opposite side, 4: returns toward standing, no slash trail, no motion lines, no effects, same character and colors
```

### 막기 · East 먼저 · 4프레임
```
sword and shield block, holds a round shield in the left hand and a sword in the right hand, the sword is a plain straight blade painted solid bright magenta #ff00ff, the shield is a plain round disc painted solid bright cyan #00ffff, both with no outline and no shading, raises the shield forward in front of the body and braces with knees bent, sword held low and back, holds the blocking pose, no effects, same character and colors
```

- 양손 무기 공격은 방패가 없으므로 위 ②(자홍색 무기만) 문장을 쓴다.
- 걷기·달리기는 빈손 그대로. 평소 방패는 등에 메고, 공격·막기 때만 손에 보이게 한다.
- 옆모습: West는 East를 뒤집어 쓰므로 왼쪽을 볼 때는 손이 바뀐다(정상).
