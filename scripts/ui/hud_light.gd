class_name HudLight
extends Control
## 빛 칸 (2026-12-17, player.json light_slot.fuel.hud_ko, hud_timer_style). 화면 아래 가운데.
## 나중에 아이템 바([빛][1][2][3][4])를 만들면 그 맨 왼쪽 칸이 된다. 지금은 빛 칸만. 게이지는 따로 두지 않는다.
## - 칸 바탕: 지금 단 빛의 그림 (횃불·등불·광부의 등잔·반사 등잔, 3배 픽셀 임시 도트). 꺼져 있으면 어둡게, 켜면 둘레가 빛남
## - 그 위 쿨타임식 원형 덮개(RadialWipe): 지나간 만큼 회색(55%)이 12시부터 시계 방향으로. 횃불은 남은 시간, 등잔류는 채운 기름
## - 20% 밑이면 칸 테두리가 붉게 깜빡. 오른쪽 아래에 가방 속 횃불 수(횃불) 또는 기름 병 수(등잔류)
## 모양은 상태창과 같은 짙은 남색 상자 + 얇은 금빛 테두리. 진짜 아이콘 그림은 roadmap 1-z.

## 칸 크기 (픽셀, 3의 배수)
@export var slot_size: float = 66.0
## 화면 아래에서 띄우는 거리 (픽셀)
@export var bottom_margin: float = 28.0
@export var blink_hz: float = 3.0

const NAVY := Color8(20, 24, 44, 220)
const GOLD := Color8(200, 168, 96)

## 임시 도트 그림 (한 글자 = 한 도트, '.' = 비움). 색은 PALETTE
const ICONS := {
	"torch": [
		"......y.......",
		".....yy..y....",
		"....yry..yy...",
		"...yrrry.yry..",
		"...yrrrryrry..",
		"..yrrwwrrrry..",
		"..yrwwwwrrry..",
		"..yrwwwwwrry..",
		"..yrrwwwrrry..",
		"...yrrrrrry...",
		"....yrrrry....",
		"....occcco....",
		"....ococco....",
		"....occcco....",
		".....obbo.....",
		".....obbo.....",
		".....obbo.....",
		".....obbo.....",
		".....obbo.....",
		".....obbo.....",
		".....oddo.....",
	],
	"lantern": [
		"......oooo......",
		".....o....o.....",
		".....o....o.....",
		"....oooooooo....",
		"...ommmmmmmmo...",
		"...oggggggggo...",
		"...ogkggggkgo...",
		"...oggglwgggo...",
		"...ogggwwgggo...",
		"...ogkgwwgkgo...",
		"...ogggwwgggo...",
		"...oggggggggo...",
		"...ogkggggkgo...",
		"...oggggggggo...",
		"...ommmmmmmmo...",
		"..oooooooooooo..",
	],
	"miner_lamp": [
		"........oo......",
		".......o..o.....",
		"......o....o....",
		"....oooooooooo..",
		"...ommmmmmmmmmo.",
		"...okkkkkkkkkko.",
		"...ogglwwlggggo.",
		"...oglwwwwlgggo.",
		"...ogglwwlggggo.",
		"...okkkkkkkkkko.",
		"..ommmmmmmmmmmmo",
		"..oooooooooooooo",
	],
	"reflector_lamp": [
		"......oooo........",
		".....o....o.......",
		"....oooooooo..ss..",
		"...ommmmmmmmo.sso.",
		"...oggggggggo.sso.",
		"...ogggglwggo.sso.",
		"...ogggwwwwgkksso.",
		"...ogggwwwwgkksso.",
		"...ogggglwggo.sso.",
		"...oggggggggo.sso.",
		"...ommmmmmmmo.sso.",
		"..oooooooooooo.ss.",
	],
}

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
	var origin := Vector2(roundf(vs.x / 2.0 - slot_size / 2.0), vs.y - bottom_margin - slot_size)
	var slot := Rect2(origin, Vector2(slot_size, slot_size))
	var font := ThemeDB.fallback_font
	var cream := Color(1, 0.95, 0.8)
	var id := str(GameState.equipment.get("light", {}).get("id", ""))
	var ratio := L.fuel_ratio() if id != "" else 0.0
	var warn := float(GameData.player.get("light_slot", {}).get("fuel", {}).get("low_warn", 0.2))
	var low := id != "" and ratio < warn
	# 칸 바탕
	draw_rect(slot, NAVY)
	draw_string(font, slot.position + Vector2(4, -6), PlayerInteract.key_text("toggle_light"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, cream)
	if id == "":
		draw_string(font, slot.get_center() + Vector2(-6, 6), "-", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.6, 0.6, 0.7))
	else:
		var col := Color.html(str(L.item().get("light_color", "#ffa040")))
		if L.lit:
			_pixel_disc(slot.get_center(), 9, Color(col.r, col.g, col.b, 0.16 + 0.05 * sin(_time * 9.0)))  # 켜진 빛
		_draw_icon(id, slot.get_center(), L.lit, col)
		# 쿨타임식 원형 덮개: 지나간 만큼 회색 (횃불 = 탄 시간, 등잔류 = 쓴 기름)
		RadialWipe.draw(self, slot, 1.0 - ratio)
		if L.is_pouring():
			draw_string(font, slot.position + Vector2(4, slot_size - 6), tr("HUD_POURING"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.9, 1.0))
		# 오른쪽 아래: 가방 속 횃불 수 또는 기름 병 수
		var spare_id := "torch" if id == "torch" else str(GameData.player.get("light_slot", {}).get("fuel", {}).get("oil_item", "lamp_oil"))
		var txt := "×%d" % GameState.bag_count(spare_id)
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var at := Vector2(slot.end.x - tw - 4, slot.end.y - 5)
		for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_string(font, at + o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0, 0, 0, 0.8))
		draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cream)
	# 테두리: 20% 밑이면 붉게 깜빡
	var border := GOLD
	if low:
		border = Color(0.95, 0.22, 0.18) if int(_time * blink_hz * 2.0) % 2 == 0 else Color(0.45, 0.12, 0.1)
	draw_rect(slot, border, false, 3.0 if low else 2.0)
	# 횃불 만드는 중: 칸 아래 진행 막대
	var cp := L.craft_progress()
	if cp >= 0.0:
		var bar := Rect2(slot.position + Vector2(0, slot_size + 6), Vector2(slot_size, 5))
		draw_rect(bar, NAVY)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * cp, bar.size.y)), Color(0.95, 0.72, 0.25))
		draw_string(font, slot.position + Vector2(0, -24), tr("HUD_CRAFTING"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, cream)


func _ps() -> float:
	return float(GameData.player.get("hud_timer_style", {}).get("pixel_scale", 3))


## 빛 아이콘 (임시 도트, ICONS). 횃불 불꽃은 일렁이고, 등잔류 유리는 빛 색. 꺼져 있으면 어둡게
func _draw_icon(id: String, c: Vector2, on: bool, light: Color) -> void:
	var rows: Array = ICONS.get(id, ICONS["lantern"])
	var ps := _ps()
	var h := rows.size()
	var w := 0
	for r in rows:
		w = maxi(w, str(r).length())
	var top := (c - Vector2(w, h) * ps / 2.0).floor()
	var flick := 0.5 + 0.5 * sin(_time * 12.0)
	var pal := {
		"o": Color(0.08, 0.06, 0.06),
		"y": Color(1.0, 0.82, 0.3),
		"r": Color(1.0, 0.45, 0.12).lerp(Color(1.0, 0.6, 0.2), flick),
		"w": Color(1.0, 0.95, 0.65),
		"c": Color(0.72, 0.6, 0.42),
		"b": Color(0.52, 0.34, 0.18),
		"d": Color(0.34, 0.22, 0.12),
		"m": Color(0.55, 0.52, 0.5),
		"k": Color(0.3, 0.29, 0.3),
		"s": Color(0.78, 0.82, 0.9),
		"g": light.lerp(Color(1, 1, 1), 0.2) if on else Color(0.35, 0.36, 0.4),
		"l": light,
	}
	for j in h:
		var row := str(rows[j])
		for i in row.length():
			var ch := row[i]
			if not pal.has(ch):
				continue
			var col: Color = pal[ch]
			if not on and ch in ["y", "r", "w", "l"]:
				col = col.darkened(0.6)  # 꺼진 불꽃·심지
			draw_rect(Rect2(top + Vector2(i, j) * ps, Vector2(ps, ps)), col)


## 도트로 칠한 동그라미 (켜진 빛의 둘레)
func _pixel_disc(c: Vector2, r: int, col: Color) -> void:
	var ps := _ps()
	var o := (c / ps).floor() * ps
	for j in range(-r, r + 1):
		for i in range(-r, r + 1):
			if Vector2(i, j).length() <= r:
				draw_rect(Rect2(o + Vector2(i, j) * ps, Vector2(ps, ps)), col)
