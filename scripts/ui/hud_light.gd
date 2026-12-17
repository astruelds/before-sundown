class_name HudLight
extends Control
## 빛 칸 + 기름 게이지 (2026-12-16, player.json light_slot.fuel.hud_ko, item_bar). 화면 아래 가운데.
## 나중에 아이템 바([빛][1][2][3][4])를 만들면 그 맨 왼쪽 칸이 된다. 지금은 빛 칸만.
## - 칸: 위에 키 글자(C), 가운데 빛 아이콘(종류마다 색: 횃불 주황·등잔 노랑·등불 하양). 꺼져 있으면 어둡게, 켜면 둘레가 빛남
## - 등잔류: 칸 오른쪽 자동차 연료계(반원 F~E + 바늘, E 쪽 20% 붉은 칸, 기름 병 수) (2026-12-17 light_slot.fuel.gauge)
## - 횃불: 칸 아이콘 위 쿨타임식 원형 덮개로 남은 시간(RadialWipe), 아래 가방 횃불 수
## 모양은 상태창과 같은 짙은 남색 상자 + 얇은 금빛 테두리.

@export var slot_size: float = 64.0
## 화면 아래에서 띄우는 거리 (픽셀)
@export var bottom_margin: float = 28.0
@export var blink_hz: float = 3.0

const NAVY := Color8(20, 24, 44, 220)
const GOLD := Color8(200, 168, 96)

var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _draw() -> void:
	var p := _player()
	if p == null or p.light == null:
		return
	var L := p.light
	var vs := get_viewport_rect().size
	var w := slot_size
	var origin := Vector2(roundf(vs.x / 2.0 - w / 2.0), vs.y - bottom_margin - slot_size)
	var slot := Rect2(origin, Vector2(slot_size, slot_size))
	# 칸
	draw_rect(slot, NAVY)
	draw_rect(slot, GOLD, false, 2.0)
	var font := ThemeDB.fallback_font
	var key := PlayerInteract.key_text("toggle_light")
	draw_string(font, slot.position + Vector2(4, -6), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.95, 0.8))
	var slot_data: Dictionary = GameState.equipment.get("light", {})
	var id := str(slot_data.get("id", ""))
	var c := slot.get_center()
	if id == "":
		draw_string(font, c + Vector2(-6, 6), "-", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.6, 0.6, 0.7))
	else:
		var col := Color.html(str(L.item().get("light_color", "#ffa040")))
		if not L.lit:
			col = col.darkened(0.55)
		else:
			draw_circle(c, slot_size * 0.42, Color(col.r, col.g, col.b, 0.18 + 0.06 * sin(_time * 9.0)))  # 켜진 빛
		_draw_icon(id, c, col)
		if L.is_pouring():
			draw_string(font, slot.position + Vector2(4, slot_size - 6), tr("HUD_POURING"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.9, 1.0))
	# 횃불 만드는 중: 칸 아래 진행 막대
	var cp := L.craft_progress()
	if cp >= 0.0:
		var bar := Rect2(slot.position + Vector2(0, slot_size + 6), Vector2(slot_size, 5))
		draw_rect(bar, NAVY)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * cp, bar.size.y)), Color(0.95, 0.72, 0.25))
		draw_string(font, slot.position + Vector2(0, -24), tr("HUD_CRAFTING"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.95, 0.8))
	# 횃불: 칸 아이콘 위에 쿨타임식 원형 덮개 (지나간 시간만큼 회색, hud_timer_style) + 아래 가방 횃불 수
	if id == "torch":
		RadialWipe.draw(self, slot.grow(-2), 1.0 - L.fuel_ratio())
		draw_string(font, Vector2(slot.end.x - 22, slot.end.y + 16), "×%d" % GameState.bag_count("torch"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.95, 0.8))
	elif id != "":
		_draw_fuel_dial(Vector2(slot.end.x + 6.0, slot.get_center().y), L.fuel_ratio())


## 자동차 연료계 (light_slot.fuel.gauge, 등잔류만): 칸 오른쪽 반원 눈금판 — 위 끝 F, 아래 끝 E, 오른쪽으로 불룩.
## 바늘은 왼쪽 가운데(축)에서 나와 기름이 줄면 F(위)에서 E(아래)로 내려간다. E 쪽 20%는 붉은 칸, 바늘이 들어가면 깜빡.
## 3배 픽셀 도트: 모든 선을 3×3 네모로 찍는다
func _draw_fuel_dial(pivot: Vector2, ratio: float) -> void:
	var gauge: Dictionary = GameData.player.get("light_slot", {}).get("fuel", {}).get("gauge", {})
	var ps := float(GameData.player.get("hud_timer_style", {}).get("pixel_scale", 3))
	var red := float(gauge.get("red_zone", 0.2))
	var R := 11  # 반지름 (도트 칸)
	var low := ratio < red
	var blink_on := int(_time * blink_hz * 2.0) % 2 == 0
	pivot = (pivot / ps).floor() * ps
	# 판 바탕 (반원) + 금빛 테두리
	for j in range(-R - 1, R + 2):
		for i in range(0, R + 2):
			var d := Vector2(i, j).length()
			if d <= R + 1.0:
				var col := GOLD if d > R else NAVY
				draw_rect(Rect2(pivot + Vector2(i, j) * ps, Vector2(ps, ps)), col)
	# 바늘 각도: 비율 1(F) = 위(-90°), 0(E) = 아래(+90°)
	var ang := func(r: float) -> float: return lerpf(PI / 2.0, -PI / 2.0, clampf(r, 0.0, 1.0))
	# 붉은 칸 (E 쪽 20%): 바깥 띠
	for k in 24:
		var r := red * float(k) / 23.0
		var v := Vector2.from_angle(ang.call(r))
		for rr in [R - 1, R - 2]:
			var cell: Vector2 = (v * float(rr)).round()
			var col := Color(0.85, 0.18, 0.14)
			if low and not blink_on:
				col = Color(0.4, 0.1, 0.08)
			draw_rect(Rect2(pivot + cell * ps, Vector2(ps, ps)), col)
	# 눈금 (0·¼·½·¾·1)
	for k in 5:
		var v := Vector2.from_angle(ang.call(k / 4.0))
		for rr in [R - 1, R - 2, R - 3] if k % 2 == 0 else [R - 1, R - 2]:
			var cell: Vector2 = (v * float(rr)).round()
			draw_rect(Rect2(pivot + cell * ps, Vector2(ps, ps)), Color(1, 0.95, 0.8))
	# 글자 F (위 끝 위), E (아래 끝 아래)
	var font := ThemeDB.fallback_font
	draw_string(font, pivot + Vector2(-2, -(R + 2) * ps - 2), "F", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.95, 0.8))
	draw_string(font, pivot + Vector2(-2, (R + 2) * ps + 12), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.95, 0.4, 0.35))
	# 바늘
	var needle_col := Color(1.0, 0.55, 0.2)
	if low:
		needle_col = Color(1, 0.25, 0.2) if blink_on else Color(0.5, 0.15, 0.1)
	var nv := Vector2.from_angle(ang.call(ratio))
	for rr in range(0, R - 2):
		var cell: Vector2 = (nv * float(rr)).round()
		draw_rect(Rect2(pivot + cell * ps, Vector2(ps, ps)), needle_col)
	draw_rect(Rect2(pivot + Vector2(-1, -1) * ps, Vector2(ps, ps) * 3), Color(0.08, 0.06, 0.06))  # 축
	draw_rect(Rect2(pivot, Vector2(ps, ps)), GOLD)
	# 기름방울 아이콘 (판 오른쪽 아래) + 가방 속 기름 병 수
	var drop := pivot + Vector2((R + 3) * ps, (R - 4) * ps)
	var oil := Color(0.95, 0.72, 0.25)
	for cell in [Vector2(1, 0), Vector2(1, 1), Vector2(0, 2), Vector2(1, 2), Vector2(2, 2), Vector2(0, 3), Vector2(1, 3), Vector2(2, 3), Vector2(1, 4)]:
		draw_rect(Rect2(drop + cell * ps, Vector2(ps, ps)), oil)
	var oil_id := str(GameData.player.get("light_slot", {}).get("fuel", {}).get("oil_item", "lamp_oil"))
	draw_string(font, drop + Vector2(-2, 6 * ps + 12), "×%d" % GameState.bag_count(oil_id), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.95, 0.8))


## 빛 아이콘 (임시 그림): 횃불 = 막대 + 불꽃, 등잔·등불 = 유리 몸 + 손잡이
func _draw_icon(id: String, c: Vector2, col: Color) -> void:
	var outline := Color(0.08, 0.06, 0.06)
	if id == "torch":
		draw_rect(Rect2(c + Vector2(-3, -2), Vector2(6, 22)), outline)
		draw_rect(Rect2(c + Vector2(-2, -1), Vector2(4, 20)), Color(0.5, 0.33, 0.18))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -2), c + Vector2(8, -2), c + Vector2(0, -22)]), col)
		draw_circle(c + Vector2(0, -6), 5, col.lightened(0.3))
		return
	draw_arc(c + Vector2(0, -12), 7, PI, TAU, 10, outline, 2.0)
	draw_rect(Rect2(c + Vector2(-10, -12), Vector2(20, 24)), outline)
	draw_rect(Rect2(c + Vector2(-8, -10), Vector2(16, 20)), col)
	draw_rect(Rect2(c + Vector2(-11, 12), Vector2(22, 4)), outline)
