# 마을 남자1 (2026-12-08)
프롤로그·1장 하슬 마을 사람. 빈손 / 몽둥이 / 낫 세 모습. 1장 농부 망자의 바탕(낫 모습을 망자 색으로 — 나중에).
- `frames/<동작>/<방향>/NN.png` : 고른 프레임, 빠진 방향은 반대쪽 좌우 반전. 어떤 방향이 원본/반전인지 `frames/report.json`.
- `pixellab_raw/` : 받은 원본 (zip 풀어 둔 것, 다시 받은 gif).
- 만드는 도구: `tools/art_pipeline/build_man1.py`, `build_man1_b.py` (효과 찌꺼기 지우기 = 파란 번개·작은 반짝이 조각).

| 동작 | 방향 | 비고 |
|---|---|---|
| plain_idle / plain_walk / plain_talk / plain_run / plain_cower | 8 | 빈손. 도망은 0~2 출발 1번, 3~8 반복. 웅크려 떨기는 5~8 반복 + 1px 떨림 |
| club_idle / club_walk / club_strike | 8 | 몽둥이. 내려치기 남서의 파란 번개 지움 |
| club_fall | 남·남동·동·북 + 반전 | 북동·북서 → 북 그림 |
| club_crouch | 동·북·남서 + 반전 | 남 → 남서, 북동·북서 → 북 그림 |
| sickle_strike | 8 | 낫 베기 (북서 = 북동 반전, 서 = 동 반전). 1장 싸움, 농부 망자 공격 |
| sickle_harvest | 5 (북동·북·남서 + 북서·남동 반전) | 프롤로그 수확. 남→남서, 동→남동, 서→남서로 보여 줌 (남·동·서는 만들지 않기로) |
