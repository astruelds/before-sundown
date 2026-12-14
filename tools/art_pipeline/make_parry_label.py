"""패링 성공 글자 "PARRY!" 도트 그림 만들기 (2026-12-14, 1-9c).

"CRITICAL!"(make_crit_label.py)과 같은 결: 굵은(2px 획) 도트 대문자, 1px 테두리.
색만 다르다: 흰 글자 + 획 아래쪽 옅은 하늘색 그늘 + 하늘색 테두리.
한국어·영어 모드 모두 이 영어 그림을 쓴다 (번역하지 않음).

실행: python3 tools/art_pipeline/make_parry_label.py
결과: assets/fx/parry/parry_label.png
"""
from pathlib import Path

from PIL import Image

WHITE = (255, 255, 255, 255)
WHITE_SHADE = (196, 232, 255, 255)  # 획 아래쪽 그늘 (아주 옅은 하늘색)
OUTLINE = (56, 160, 230, 255)       # 하늘색 테두리

GLYPHS = {
    "P": ["##### ", "######", "##  ##", "##  ##", "######", "##### ", "##    ", "##    ", "##    "],
    "A": [" #### ", "######", "##  ##", "##  ##", "######", "######", "##  ##", "##  ##", "##  ##"],
    "R": ["##### ", "######", "##  ##", "##  ##", "######", "##### ", "## ## ", "##  ##", "##  ##"],
    "Y": ["##  ##", "##  ##", "##  ##", "######", " #### ", "  ##  ", "  ##  ", "  ##  ", "  ##  "],
    "!": ["##"] * 6 + ["  "] + ["##"] * 2,
}
TEXT = "PARRY!"
GAP = 1
PAD = 1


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
    for (px, py) in filled:
        for oy in (-1, 0, 1):
            for ox in (-1, 0, 1):
                q = (px + ox, py + oy)
                if q not in filled and 0 <= q[0] < width and 0 <= q[1] < height:
                    im.putpixel(q, OUTLINE)
    for (px, py) in filled:
        im.putpixel((px, py), WHITE_SHADE if (px, py + 1) not in filled else WHITE)

    out = root / "assets/fx/parry/parry_label.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out)
    print(out, im.size)


if __name__ == "__main__":
    main()
