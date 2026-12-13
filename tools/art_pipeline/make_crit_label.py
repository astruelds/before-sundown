"""치명타 글자 "CRITICAL!" 도트 그림 만들기 (2026-12-13).

예전 그림(assets/fx/crit/crit_label.png, "치명!")과 같은 결:
  굵은(2px 획) 도트 대문자, 금색 글자, 획 아래쪽은 한 단계 어두운 금색, 1px 어두운 테두리.
한국어·영어 모드 모두 이 영어 그림을 쓴다 (번역하지 않음).

실행: python3 tools/art_pipeline/make_crit_label.py
결과: assets/fx/crit/crit_label_critical.png (예전 그림은 지우지 않고 남겨 둔다)
"""
from pathlib import Path

from PIL import Image

GOLD = (242, 196, 46, 255)       # 예전 그림의 글자 금색
GOLD_DARK = (171, 136, 35, 255)  # 획 아래쪽 그늘
OUTLINE = (27, 14, 14, 255)      # 어두운 테두리

# 글자 모양 (9줄, '#' = 칠함). 획 굵기 2px
GLYPHS = {
    "C": [" #####", "######", "##    ", "##    ", "##    ", "##    ", "##    ", "######", " #####"],
    "R": ["##### ", "######", "##  ##", "##  ##", "######", "##### ", "## ## ", "##  ##", "##  ##"],
    "I": ["##"] * 9,
    "T": ["######", "######"] + ["  ##  "] * 7,
    "A": [" #### ", "######", "##  ##", "##  ##", "######", "######", "##  ##", "##  ##", "##  ##"],
    "L": ["##   "] * 7 + ["#####", "#####"],
    "!": ["##"] * 6 + ["  "] + ["##"] * 2,
}
TEXT = "CRITICAL!"
GAP = 1      # 글자 사이
PAD = 1      # 테두리 자리


def main() -> None:
    root = Path(__file__).resolve().parents[2]
    width = sum(len(GLYPHS[c][0]) for c in TEXT) + GAP * (len(TEXT) - 1) + PAD * 2
    height = 9 + PAD * 2
    filled = set()
    x = PAD
    for c in TEXT:
        rows = GLYPHS[c]
        for y, row in enumerate(rows):
            for dx, ch in enumerate(row):
                if ch == "#":
                    filled.add((x + dx, PAD + y))
        x += len(rows[0]) + GAP

    im = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    # 1) 테두리: 칠한 칸의 이웃(8방향) 중 빈 칸
    for (px, py) in filled:
        for oy in (-1, 0, 1):
            for ox in (-1, 0, 1):
                q = (px + ox, py + oy)
                if q not in filled and 0 <= q[0] < width and 0 <= q[1] < height:
                    im.putpixel(q, OUTLINE)
    # 2) 글자: 바로 아래가 비어 있으면 그늘색, 아니면 금색
    for (px, py) in filled:
        im.putpixel((px, py), GOLD_DARK if (px, py + 1) not in filled else GOLD)

    out = root / "assets/fx/crit/crit_label_critical.png"
    im.save(out)
    print(out, im.size)


if __name__ == "__main__":
    main()
