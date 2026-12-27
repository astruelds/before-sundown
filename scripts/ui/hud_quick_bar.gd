class_name HudQuickBar
extends Control
## 소모품 퀵슬롯 칸 1~4 (2026-12-17, player.json quickslots.items). 왼쪽 위 상태창 바로 오른쪽 (place: x = 상태창 끝 + 12, y = 24).
## - 칸 틀: assets/ui/hud_buttons/btn_frame_normal.png (켜져 있으면 btn_frame_hover.png), 화면에서 1.5배
## - 칸 안: 물건 그림(임시 도트, 3배 픽셀) · 왼쪽 위 키 글자 · 오른쪽 아래 개수 · 빵·약 자동 사용이면 오른쪽 위 작은 A
## - 켜 둔 것(성수·성유·밤눈 포션)은 쿨타임식 원형 덮개(RadialWipe)로 지나간 시간
## - 비었거나 0개면 흐리게. 숨어 있으면 칸 전체를 어둡게 (모두 멈춤)
## - 칸을 클릭하면 PlayerQuickItems.click (켜기/끄기, 빵·약은 자동 사용 켜기/끄기). 마우스를 올리면 "이름 [키]"

const FRAME := "res://assets/ui/hud_buttons/btn_frame_normal.png"
const FRAME_ON := "res://assets/ui/hud_buttons/btn_frame_hover.png"
const SLOTS := ["1", "2", "3", "4"]

## 칸 하나 크기 (틀 42px × 1.5)
@export var slot_px: float = 63.0
@export var gap: float = 6.0
## 상태창에서 떨어진 거리 (place: 상태창 끝 + 12)
@export var after_status: float = 12.0
@export var top: float = 24.0

## 임시 도트 그림 (한 글자 = 한 도트). 진짜 그림은 docs/quickslot_icons.md
const ICONS := {
	"bread": [
		"...oooooo...",
		"..obbbbbbo..",
		".obblbblbbo.",
		"obbbbbbbbbbo",
		"obbbbbbbbbbo",
		"oddddddddddo",
		".oooooooooo.",
	],
	"bottle": [
		"....oooo....",
		"....okko....",
		".....oo.....",
		"....o..o....",
		"...ollllo...",
		"..ollllllo..",
		"..oLLLLLLo..",
		"..oLLLLLLo..",
		"..oLLLLLLo..",
		"...oLLLLo...",
		"....oooo....",
	],
	"herb": [
		".....oo.....",
		"..oooLLoo...",
		".oLLoLLoLo..",
		".oLLLoLLLLo.",
		"..oLLoLLLo..",
		"...oLoLoo...",
		"....oooo....",
		"....okko....",
		".....ok.....",
		".....oo.....",
	],
	"roll": [
		"..oooooooo..",
		".owwwwwwwwo.",
		".owooowwwwo.",
		".owowowLwwo.",
		".owooowLwwo.",
		".owwwwLLLwo.",
		".owwwwwLwwo.",
		".owwwwwwwwoo",
		"..oooooowwwo",
		".......ooooo",
	],
	"holy": [
		"....oooo....",
		"....okko....",
		".....oo.....",
		"....o..o....",
		"...ollllo...",
		"..olllwllo..",
		"..oLLwwwLo..",
		"..oLLLwLLo..",
		"..oLLLwLLo..",
		"...oLLLLo...",
		"....oooo....",
	],
	"eye": [
		"....oooo....",
		"....okko....",
		".....oo.....",
		"....o..o....",
		"...ollllo...",
		"..ollllllo..",
		"..oLwwwwLo..",
		"..owLeeLwo..",
		"..oLwwwwLo..",
		"...oLLLLo...",
		"....oooo....",
	],
}
## 물건 → (그림, 물 색)
const LOOK := {
	"food": ["bread", Color(0.85, 0.6, 0.3)],
	"medicine": ["bottle", Color(0.85, 0.2, 0.25)],
	"holy_water": ["holy", Color(0.45, 0.7, 0.95)],
	"holy_oil": ["holy", Color(0.95, 0.78, 0.3)],
	"night_eye_potion": ["eye", Color(0.55, 0.4, 0.85)],
}

var _frame: Texture2D
var _frame_on: Texture2D


func _ready() -> void:
	_frame = load(FRAME)
	_frame_on = load(FRAME_ON)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_place()


func _place() -> void:
	var status := get_parent().get_node_or_null("Status") as Control
	var x := 24.0
	if status:
		x = status.position.x + status.size.x * status.scale.x + after_status
	position = Vector2(roundf(x), top)
	size = Vector2(slot_px * SLOTS.size() + gap * (SLOTS.size() - 1), slot_px)


func _process(_delta: float) -> void:
	queue_redraw()


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _slot_rect(i: int) -> Rect2:
	return Rect2(Vector2(i * (slot_px + gap), 0), Vector2(slot_px, slot_px))


func _slot_at(local: Vector2) -> String:
	for i in SLOTS.size():
		if _slot_rect(i).has_point(local):
			return SLOTS[i]
	return ""


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var p := _player()
		var slot := _slot_at(mb.position)
		if p and p.quick and slot != "":
			p.quick.click(slot)
		accept_event()


func _get_tooltip(at: Vector2) -> String:
	var slot := _slot_at(at)
	var e: Dictionary = GameState.quick_items.get(slot, {})
	if slot == "" or e.is_empty():
		return ""
	var tip := "%s [%s]" % [_name_of(str(e.get("id", ""))), PlayerInteract.key_text("item_" + slot)]
	var p := _player()
	if p and p.quick and not p.quick.is_toggle_item(slot):
		tip += "\n" + tr("QUICK_AUTO_TIP_ON" if bool(e.get("auto", false)) else "QUICK_AUTO_TIP_OFF")
	return tip


func _name_of(id: String) -> String:
	var lang := TranslationServer.get_locale().substr(0, 2)
	for table in [GameData.consumables, GameData.foods, GameData.medicines, GameData.materials]:
		var d: Variant = table.get(id) if table is Dictionary else null
		if d is Dictionary:
			return str(d.get("name_en" if lang == "en" else "name_ko", id))
	return id


func _look(id: String) -> Array:
	if LOOK.has(id):
		return LOOK[id]
	if id.begins_with("herb_"):
		return ["herb", Color(0.4, 0.68, 0.35)]
	if id == "bandage":
		return ["roll", Color(0.8, 0.25, 0.25)]
	if id.begins_with("food_"):
		return LOOK["food"]
	return LOOK["medicine"]


func _draw() -> void:
	var p := _player()
	var paused := p != null and p.is_hidden()
	var font := ThemeDB.fallback_font
	var cream := Color(1, 0.95, 0.8)
	for i in SLOTS.size():
		var slot: String = SLOTS[i]
		var r := _slot_rect(i)
		var e: Dictionary = GameState.quick_items.get(slot, {})
		var on := bool(e.get("on", false))
		draw_texture_rect(_frame_on if on else _frame, r, false, Color(1, 1, 1, 0.92))
		var id := str(e.get("id", ""))
		var count := int(e.get("count", 0))
		if id != "":
			var look := _look(id)
			_draw_icon(ICONS[look[0]], r.get_center(), look[1], count > 0)
			if p and p.quick and p.quick.wipe_ratio(slot) > 0.0:
				RadialWipe.draw(self, r.grow(-6), p.quick.wipe_ratio(slot))  # 켠 것의 지나간 시간, 포션 대기시간
			_outlined(font, "%d" % count, Vector2(r.end.x - 6, r.end.y - 6), 15, cream, true)
			if p and p.quick and not p.quick.is_toggle_item(slot):
				_draw_auto(font, r, bool(e.get("auto", false)))
		_outlined(font, slot, r.position + Vector2(6, 17), 14, cream, false)
		if paused:
			draw_rect(r, Color(0, 0, 0, 0.45))
		if p and p.quick and p.quick.is_refused(slot):
			draw_rect(r.grow(-4), Color(0, 0, 0, 0.5))  # 못 먹음·약 대기 중: 잠깐 흐리게


## 자동 사용 표시 (칸을 클릭할 때마다 켜짐 ↔ 꺼짐): 켜짐 = 초록 바탕의 A와 초록 테두리, 꺼짐 = 흐린 A
func _draw_auto(font: Font, r: Rect2, on: bool) -> void:
	var tag := Rect2(r.end.x - 21, r.position.y + 5, 16, 16)
	if on:
		draw_rect(r.grow(-3), Color(0.45, 0.9, 0.45), false, 2.0)
		draw_rect(tag, Color(0.2, 0.55, 0.25))
	_outlined(font, "A", Vector2(tag.end.x - 3, tag.end.y - 3), 13, Color(1, 1, 1) if on else Color(0.7, 0.7, 0.7, 0.5), true)


## 오른쪽 맞춤(right)이면 at의 x가 글자 끝
func _outlined(font: Font, txt: String, at: Vector2, fs: int, col: Color, right: bool) -> void:
	if right:
		at.x -= font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_string(font, at + o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.85))
	draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_icon(rows: Array, c: Vector2, liquid: Color, has: bool) -> void:
	var ps := float(GameData.player.get("hud_timer_style", {}).get("pixel_scale", 3))
	var w := 0
	for row in rows:
		w = maxi(w, str(row).length())
	var tl := (c - Vector2(w, rows.size()) * ps / 2.0).floor()
	var pal := {
		"o": Color(0.08, 0.06, 0.06),
		"k": Color(0.55, 0.4, 0.25),       # 마개
		"l": Color(0.82, 0.86, 0.9, 0.55), # 빈 유리
		"L": liquid,
		"w": Color(1, 1, 0.92),
		"e": Color(0.15, 0.08, 0.2),
		"b": liquid,
		"d": liquid.darkened(0.35),
	}
	for j in rows.size():
		var row := str(rows[j])
		for i in row.length():
			var ch := row[i]
			if not pal.has(ch):
				continue
			var col: Color = pal[ch]
			if not has:
				col = Color(col.v, col.v, col.v, col.a * 0.45)  # 0개: 흐리게
			draw_rect(Rect2(tl + Vector2(i, j) * ps, Vector2(ps, ps)), col)
