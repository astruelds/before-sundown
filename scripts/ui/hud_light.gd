class_name HudLight
extends Control
## 빛 칸 + 기름 게이지 (2026-12-16, player.json light_slot.fuel.hud_ko, item_bar). 화면 아래 가운데.
## 나중에 아이템 바([빛][1][2][3][4])를 만들면 그 맨 왼쪽 칸이 된다. 지금은 빛 칸만.
## - 칸: 위에 키 글자(C), 가운데 빛 아이콘(종류마다 색: 횃불 주황·등잔 노랑·등불 하양). 꺼져 있으면 어둡게, 켜면 둘레가 빛남
## - 칸 오른쪽 세로 게이지 = 남은 기름(횃불은 남은 시간). 20% 밑이면 빨갛게 깜빡
## - 게이지 아래 작은 숫자 = 가방의 예비 (횃불은 남은 횃불 수, 등잔은 기름 병 수)
## 모양은 상태창과 같은 짙은 남색 상자 + 얇은 금빛 테두리.

@export var slot_size: float = 64.0
@export var gauge_size: Vector2 = Vector2(12, 64)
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
	var w := slot_size + 8.0 + gauge_size.x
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
	# 기름 게이지 (세로)
	var g := Rect2(slot.end.x + 8.0, slot.position.y, gauge_size.x, gauge_size.y)
	draw_rect(g, NAVY)
	var r := L.fuel_ratio() if id != "" else 0.0
	var warn := float(GameData.player.get("light_slot", {}).get("fuel", {}).get("low_warn", 0.2))
	var fill := Color(0.95, 0.72, 0.25)
	if r < warn:
		fill = Color(0.9, 0.2, 0.15) if int(_time * blink_hz * 2.0) % 2 == 0 else Color(0.45, 0.12, 0.1)
	var h := roundf((g.size.y - 4.0) * r)
	draw_rect(Rect2(g.position.x + 2, g.end.y - 2 - h, g.size.x - 4, h), fill)
	draw_rect(g, GOLD, false, 1.0)
	# 기름방울 아이콘 (게이지 위)
	var drop := Vector2(g.get_center().x, g.position.y - 10)
	draw_circle(drop + Vector2(0, 2), 4, Color(0.95, 0.72, 0.25))
	draw_colored_polygon(PackedVector2Array([drop + Vector2(-4, 2), drop + Vector2(4, 2), drop + Vector2(0, -5)]), Color(0.95, 0.72, 0.25))
	# 가방 예비: 횃불이면 횃불 수, 등잔이면 기름 병 수
	var spare_id := "torch" if id == "torch" else str(GameData.player.get("light_slot", {}).get("fuel", {}).get("oil_item", "lamp_oil"))
	draw_string(font, Vector2(g.position.x - 2, slot.end.y + 16), "×%d" % GameState.bag_count(spare_id), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.95, 0.8))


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
