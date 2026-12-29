"""물 타일과 돌길·다리 타일 그림을 만든다 (임시 그림, 9장 지하 수로).
  python3 tools/art_pipeline/make_water_tiles.py
나오는 것: assets/tiles/water_tiles.png (흐르는 물, 가로 16장이 한 바퀴) / assets/tiles/waterway_tiles.png (돌길·다리·물가 턱)
타일 번호는 assets/tiles/test_tileset.tres의 1번·2번 묶음(source)과 같다."""
import math, random
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "assets/tiles"
T, N, FRAMES = 32, 4, 16          # 타일 크기, 무늬 한 판 = 4x4 타일, 움직임 장 수
P = T * N                          # 무늬 한 판 128px. 한 장에 8px씩 흘러 16장이면 제자리


def flow_pattern(phase):
    """오른쪽으로 흐르는 깊은 물 한 판. phase 0~1 = 물결 굽이의 때"""
    im = Image.new("RGB", (P, P))
    px = im.load()
    for y in range(P):
        for x in range(P):
            a = 2 * math.pi
            w = math.sin(a * (2 * y / P + 0.35 * math.sin(a * (x / P)))) + 0.6 * math.sin(a * (3 * y / P - x / P))
            k = 0 if w < -0.5 else (1 if w < 0.7 else 2)
            px[x, y] = [(12, 26, 40), (16, 35, 51), (21, 45, 62)][k]
    d = ImageDraw.Draw(im)
    r = random.Random(7)
    for i in range(34):            # 물살 줄무늬
        x, y, n = r.randrange(P), r.randrange(3, P - 3), r.randrange(14, 46)
        c = [(44, 84, 104), (60, 108, 126), (112, 156, 166)][0 if i < 16 else (1 if i < 28 else 2)]
        for j in range(n):
            yy = y + round(1.6 * math.sin(2 * math.pi * ((x + j) / P + phase)))
            im.putpixel(((x + j) % P, yy % P), c)
            if 0.2 * n < j < 0.7 * n:
                im.putpixel(((x + j) % P, (yy + 1) % P), tuple(int(v * 0.72) for v in c))
    return im


def shallow_pattern(phase):
    """발목까지 오는 잔잔한 물 한 판: 바닥 돌이 비친다"""
    im = Image.new("RGB", (P, P), (58, 74, 76))
    d = ImageDraw.Draw(im)
    for y in range(0, P, 32):      # 비치는 바닥 돌
        for x in range(-16, P, 32):
            d.rectangle([x + (y // 32 % 2) * 16, y, x + (y // 32 % 2) * 16 + 31, y + 31], outline=(49, 64, 67))
    r = random.Random(3)
    for i in range(20):
        x, y, n = r.randrange(P), r.randrange(P), r.randrange(8, 20)
        s = 0.5 + 0.5 * math.sin(2 * math.pi * (phase + i / 20))
        c = tuple(int(a + (b - a) * s) for a, b in zip((58, 74, 76), (112, 136, 134)))
        for j in range(n):
            im.putpixel(((x + j + round(3 * s)) % P, y), c)
    return im


def roll(im, dx):
    out = Image.new("RGB", (P, P)); out.paste(im, (dx, 0)); out.paste(im, (dx - P, 0)); return out


def water_sheet():
    sheet = Image.new("RGBA", (T * FRAMES, T * 48))
    for f in range(FRAMES):
        h = roll(flow_pattern(f / FRAMES), f * P // FRAMES)
        for k, im in enumerate((h, h.transpose(Image.TRANSPOSE), shallow_pattern(f / FRAMES))):
            for ty in range(N):
                for tx in range(N):
                    sheet.paste(im.crop((tx * T, ty * T, tx * T + T, ty * T + T)), (f * T, (k * 16 + ty * 4 + tx) * T))
    return sheet


def stone(seed):
    """돌길: 갈색 큰 판석 (회색 벽돌 벽과 헷갈리지 않게)"""
    r = random.Random(seed)
    v = r.randrange(-4, 5)
    im = Image.new("RGBA", (T, T), (86 + v, 74 + v, 60 + v, 255)); d = ImageDraw.Draw(im)
    d.line([0, 31, 31, 31], fill=(62, 53, 44, 255)); d.line([31, 0, 31, 31], fill=(62, 53, 44, 255))
    if seed % 4 == 1: d.line([15, 0, 15, 30], fill=(62, 53, 44, 255))
    if seed % 4 == 2: d.line([0, 15, 30, 15], fill=(62, 53, 44, 255))
    for _ in range(12):
        im.putpixel((r.randrange(1, 30), r.randrange(1, 30)), r.choice([(100, 88, 72, 255), (74, 64, 52, 255), (78, 82, 58, 255)]))
    return im


def deck(base, horizontal, first, last):
    """다리 한 칸. first/last = 다리 폭의 첫·마지막 줄 (난간 턱과 그늘을 그린다). horizontal = 좌우로 건너는 다리"""
    im = base.copy(); d = ImageDraw.Draw(im)
    if first:
        d.rectangle([0, 0, 31, 4], fill=(134, 130, 122, 255)); d.line([0, 5, 31, 5], fill=(66, 64, 62, 255))
    if last:
        d.rectangle([0, 23, 31, 27], fill=(134, 130, 122, 255)); d.rectangle([0, 28, 31, 31], fill=(40, 40, 44, 255))
    return im if horizontal else im.transpose(Image.TRANSPOSE)


def plank():
    im = Image.new("RGBA", (T, T), (12, 26, 40, 255)); d = ImageDraw.Draw(im)
    for i, (y, h) in enumerate(((3, 8), (12, 7), (20, 8))):   # 길게 놓은 널 셋
        d.rectangle([0, y, 31, y + h - 1], fill=[(122, 88, 56, 255), (108, 76, 47, 255), (128, 94, 60, 255)][i])
        d.line([0, y + h - 1, 31, y + h - 1], fill=(70, 48, 32, 255))
        d.line([4 + 9 * i, y + 3, 15 + 6 * i, y + 3], fill=(92, 64, 40, 255))
    d.rectangle([14, 2, 17, 28], fill=(84, 58, 36, 255))       # 가로로 댄 나무
    return im


def edge(mask):
    """물가 턱: 물 타일 위에 덧그린다. 1 위 2 오른쪽 4 아래 8 왼쪽에 땅이 있다"""
    im = Image.new("RGBA", (T, T), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    if mask & 1:                   # 위쪽 땅: 돌벽 앞면이 보이고 그 아래 그늘과 물거품
        d.rectangle([0, 0, 31, 9], fill=(62, 61, 62, 255)); d.line([0, 0, 31, 0], fill=(140, 137, 128, 255))
        for x in (7, 23): d.line([x, 1, x, 9], fill=(46, 46, 48, 255))
        d.rectangle([0, 10, 31, 15], fill=(4, 10, 18, 120))
        for x in range(0, T, 4): d.line([x, 10 + (x // 4 % 2), x + 2, 10 + (x // 4 % 2)], fill=(126, 160, 166, 190))
    if mask & 2: d.rectangle([28, 0, 31, 31], fill=(74, 72, 72, 255)); d.line([27, 0, 27, 31], fill=(96, 134, 144, 150))
    if mask & 8: d.rectangle([0, 0, 3, 31], fill=(74, 72, 72, 255)); d.line([4, 0, 4, 31], fill=(96, 134, 144, 150))
    if mask & 4: d.rectangle([0, 29, 31, 31], fill=(140, 137, 128, 255)); d.line([0, 28, 31, 28], fill=(96, 134, 144, 150))
    return im


def stairs():
    """돌계단 한 칸 (위가 높은 쪽)"""
    im = stone(20); d = ImageDraw.Draw(im)
    for k in range(4):
        d.rectangle([0, k * 8, 31, k * 8 + 4], fill=(128 - k * 6, 116 - k * 6, 100 - k * 6, 255))
        d.rectangle([0, k * 8 + 5, 31, k * 8 + 7], fill=(48, 42, 38, 255))
    return im


def hole(inflow):
    """물길 끝의 쇠창살 구멍. inflow = 위쪽 벽에서 물이 들어오는 곳, 아니면 아래로 빠지는 곳"""
    im = edge(1 if inflow else 4); d = ImageDraw.Draw(im)
    y0, y1 = (1, 13) if inflow else (17, 28)
    d.rectangle([2, y0, 29, y1], fill=(6, 10, 16, 255))
    for x in (5, 12, 19, 26): d.line([x, y0, x, y1], fill=(104, 104, 108, 255), width=2)
    if inflow:
        for x in range(3, 29, 3): d.line([x, 14 + x % 2, x, 20 + x % 5], fill=(126, 160, 166, 200))
    return im


def land_sheet():
    sheet = Image.new("RGBA", (T * 16, T * 2), (0, 0, 0, 0))
    s = stone(20)
    p = plank()
    tiles = [stone(i) for i in range(4)] + [deck(s, True, True, False), deck(s, True, False, True), deck(s, False, True, False), deck(s, False, False, True), p, p.transpose(Image.TRANSPOSE), stairs(), hole(True), hole(False)]
    for i, t in enumerate(tiles): sheet.paste(t, (i * T, 0))
    for m in range(1, 16): sheet.paste(edge(m), (m * T, T))
    return sheet


water_sheet().save(OUT / "water_tiles.png")
land_sheet().save(OUT / "waterway_tiles.png")
print("OK", OUT)
