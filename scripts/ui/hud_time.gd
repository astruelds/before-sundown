class_name HudTime
extends TextureRect
## 화면 오른쪽 위 시간 표시 (1-12b, docs/game_data.md 1-1, player.json time.hud). 숫자 없음.
## 산 두 개 사이 하늘에 해가 왼쪽 산 뒤에서 떠올라 호를 그리며 오른쪽 산 뒤로 지고, 밤엔 보라 달이 같은 길로.
## 하늘색: 아침 연한 하늘 → 한낮 파랑 → 낮의 끝 붉게 + 작은 종 → 밤 검은 보라와 별 → 밤의 끝 산마루가 푸르게.
## 해가 오른쪽 산마루에 닿으면 낮이 끝나기 2분 전 (종이 울리는 때).
## 그림 파일 없이 64x28 도트 그림(Image)을 코드로 한 점씩 칠하고, 화면에는 3배(192x84)로 키운다 (Nearest).
## 던전의 "돌 테두리 안에 흐릿하게"는 던전을 만들 때.

## 도트 그림 크기 (player.json time.hud.size_px)
const W := 64
const H := 28

## 화면 배율 (64x28 → 192x84)
@export var ui_scale: int = 3
## 화면 오른쪽 위에서 떨어진 거리 (픽셀)
@export var margin: Vector2 = Vector2(24, 24)
## 그림을 다시 칠하는 간격 (초). 해는 몇 분에 한 칸씩 움직이니 자주 칠할 필요가 없다
@export var redraw_s: float = 0.25

## 해·달이 지나가는 길: 왼쪽 끝 → 오른쪽 끝, 가장 높이 뜬 높이
const PATH_X0 := 3.0
const PATH_X1 := 61.0
const PATH_BOTTOM := 26.0
const PATH_RISE := 19.0
const PATH_ROUND := 0.25
## 산: 왼쪽 산 꼭대기, 오른쪽 산 꼭대기, 비탈 기울기 (칸마다 몇 줄 내려가나)
const LEFT_PEAK := Vector2(3, 13)
const RIGHT_PEAK := Vector2(61, 12)
const SLOPE := 0.85
## 별 자리 (밤)
const STARS := [Vector2i(9, 4), Vector2i(17, 8), Vector2i(24, 3), Vector2i(31, 6), Vector2i(38, 2),
	Vector2i(44, 7), Vector2i(50, 4), Vector2i(55, 9), Vector2i(13, 11), Vector2i(36, 10), Vector2i(27, 12)]

var _img: Image
var _tex: ImageTexture
var _time: float = 0.0
var _left: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stretch_mode = TextureRect.STRETCH_SCALE
	_img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_tex = ImageTexture.create_from_image(_img)
	texture = _tex
	size = Vector2(W, H) * ui_scale
	# 오른쪽 위에 붙인다
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	position = Vector2(get_viewport_rect().size.x - size.x - margin.x, margin.y)
	_paint()


func _process(delta: float) -> void:
	_time += delta
	_left -= delta
	if _left <= 0.0:
		_left = redraw_s
		_paint()


## 해·달 자리 (p = 지금 때가 지난 정도 0~1)
## 높이는 sin을 PATH_ROUND 제곱해 윗부분을 납작하게: 양 끝에서 가파르게 뜨고 져서
## 낮이 끝나기 2분 전(95%)쯤 해가 오른쪽 산마루에 걸린다
static func body_pos(p: float) -> Vector2:
	return Vector2(lerpf(PATH_X0, PATH_X1, p), PATH_BOTTOM - PATH_RISE * pow(sin(PI * clampf(p, 0.0, 1.0)), PATH_ROUND))


## 이 칸(x)의 산마루 높이 (y가 이보다 크면 산). 산이 없는 가운데는 H (땅만)
static func ridge_y(x: float) -> float:
	var l := LEFT_PEAK.y + absf(x - LEFT_PEAK.x) * SLOPE
	var r := RIGHT_PEAK.y + absf(x - RIGHT_PEAK.x) * SLOPE
	return minf(minf(l, r), H - 3.0)


## 낮이 끝나기 2분 전 = 지금 낮의 몇 % 지점인가
func _warn_p() -> float:
	var t: Dictionary = GameData.player.get("time", {})
	var day_s := float(t.get("day_minutes", 40)) * 60.0
	return 1.0 - float(t.get("dusk_warning_before_night_minutes", 2)) * 60.0 / day_s


func _paint() -> void:
	var night: bool = GameState.is_night
	var p: float = TimeManager.progress()
	var warn_p := _warn_p()
	# ---- 하늘 위·아래 색
	var top: Color
	var bottom: Color
	if not night:
		var morning_top := Color(0.55, 0.75, 0.93)
		var morning_bottom := Color(0.88, 0.93, 0.98)
		var noon_top := Color(0.26, 0.5, 0.86)
		var noon_bottom := Color(0.62, 0.8, 0.97)
		var dusk_top := Color(0.45, 0.25, 0.42)
		var dusk_bottom := Color(0.97, 0.5, 0.28)
		if p < 0.3:
			var k := p / 0.3
			top = morning_top.lerp(noon_top, k)
			bottom = morning_bottom.lerp(noon_bottom, k)
		elif p < warn_p - 0.08:
			top = noon_top
			bottom = noon_bottom
		else:
			# 한낮 → 금빛 → 붉은 노을 (파랑과 주황을 바로 섞으면 잿빛이 돼서 금빛을 거친다)
			var k := clampf((p - (warn_p - 0.08)) / 0.1, 0.0, 1.0)
			var gold_bottom := Color(1.0, 0.82, 0.55)
			top = noon_top.lerp(dusk_top, k)
			bottom = noon_bottom.lerp(gold_bottom, k * 2.0) if k < 0.5 else gold_bottom.lerp(dusk_bottom, k * 2.0 - 1.0)
	else:
		top = Color(0.06, 0.04, 0.14)
		bottom = Color(0.2, 0.12, 0.3)
		if p > 0.85:  # 밤의 끝: 아래쪽 하늘이 푸르게
			bottom = bottom.lerp(Color(0.3, 0.42, 0.68), (p - 0.85) / 0.15)
	# ---- 산 색 (몸, 산마루 테두리)
	var hill: Color
	var rim: Color
	if night:
		hill = Color(0.09, 0.08, 0.16)
		rim = Color(0.22, 0.18, 0.34)
		if p > 0.85:
			rim = rim.lerp(Color(0.45, 0.62, 0.95), (p - 0.85) / 0.15)
	else:
		hill = Color(0.27, 0.33, 0.22)
		rim = Color(0.42, 0.48, 0.3)
		if p > warn_p - 0.08:
			var k := clampf((p - (warn_p - 0.08)) / 0.1, 0.0, 1.0)
			hill = hill.lerp(Color(0.2, 0.15, 0.18), k)
			rim = rim.lerp(Color(0.75, 0.42, 0.3), k)

	# ---- 하늘 (4단 띠로 나눠 도트 느낌)
	for y in H:
		var k := floorf(float(y) / H * 4.0) / 3.0
		var c := top.lerp(bottom, k)
		for x in W:
			_img.set_pixel(x, y, c)
	# ---- 별 (밤, 조금씩 반짝)
	if night:
		for i in STARS.size():
			var s: Vector2i = STARS[i]
			var a := 0.55 + 0.45 * sin(_time * 1.7 + i * 1.3)
			_img.set_pixel(s.x, s.y, _img.get_pixel(s.x, s.y).lerp(Color(1, 0.95, 0.85), a))
	# ---- 해·달 (산보다 먼저 칠해 산 뒤로 숨는다)
	var c := body_pos(p)
	var core: Color
	var glow: Color
	if night:
		core = Color(0.78, 0.6, 0.95)   # 보라 달
		glow = Color(0.5, 0.35, 0.7)
	else:
		core = Color(1.0, 0.92, 0.55)
		glow = Color(1.0, 0.75, 0.35)
		if p > warn_p - 0.08:
			core = core.lerp(Color(1.0, 0.6, 0.3), clampf((p - (warn_p - 0.08)) / 0.1, 0.0, 1.0))
		if GameState.veil_stage >= 2:  # 장막 2단계부터 해가 보랏빛
			core = core.lerp(Color(0.8, 0.55, 0.9), 0.6)
	var cx := roundi(c.x)
	var cy := roundi(c.y)
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var d := Vector2(dx, dy).length()
			var px := cx + dx
			var py := cy + dy
			if px < 0 or py < 0 or px >= W or py >= H:
				continue
			if d <= 2.6:
				_img.set_pixel(px, py, core)
			elif d <= 3.6:
				_img.set_pixel(px, py, _img.get_pixel(px, py).lerp(glow, 0.55))
	if night:  # 달의 그늘 (초승달처럼 한쪽만)
		for dy in range(-2, 3):
			for dx in range(0, 3):
				if Vector2(dx + 1, dy).length() <= 2.2:
					var px := cx + dx
					var py := cy + dy
					if px >= 0 and py >= 0 and px < W and py < H:
						_img.set_pixel(px, py, _img.get_pixel(px, py).lerp(top, 0.7))
	# ---- 산과 땅
	for x in W:
		var r := ceili(ridge_y(x + 0.5))
		for y in range(r, H):
			_img.set_pixel(x, y, rim if y == r else hill)
	# ---- 작은 종 (낮의 끝, 깜빡임)
	if not night and p >= warn_p and fmod(_time, 1.0) < 0.7:
		var bell := Color(1.0, 0.85, 0.35)
		for pt in [Vector2i(31, 2), Vector2i(30, 3), Vector2i(31, 3), Vector2i(32, 3), Vector2i(30, 4), Vector2i(31, 4), Vector2i(32, 4),
				Vector2i(29, 5), Vector2i(30, 5), Vector2i(31, 5), Vector2i(32, 5), Vector2i(33, 5), Vector2i(31, 6)]:
			_img.set_pixel(pt.x, pt.y, bell)
	# ---- 테두리: 짙은 남색 + 얇은 금빛 (대화창·HUD와 같은 모양)
	var gold := Color(0.85, 0.7, 0.4)
	for x in W:
		_img.set_pixel(x, 0, gold)
		_img.set_pixel(x, H - 1, gold)
	for y in H:
		_img.set_pixel(0, y, gold)
		_img.set_pixel(W - 1, y, gold)
	for pt in [Vector2i(0, 0), Vector2i(W - 1, 0), Vector2i(0, H - 1), Vector2i(W - 1, H - 1)]:
		_img.set_pixel(pt.x, pt.y, Color(0, 0, 0, 0))  # 모서리를 깎아 둥글게
	_tex.update(_img)
