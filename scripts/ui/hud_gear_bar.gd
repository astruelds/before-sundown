class_name HudGearBar
extends Control
## 장비 퀵슬롯 (화면 오른쪽 아래, player.json quickslots.equipped·gear): [5 던질 것][6 손에 든 것]  [7][8][9 바꿔 들 것]
## - 6번은 저절로 채워진다. 노란 테두리, 바꾸는 0.4초 동안 원형 덮개
## - 5번은 던질 것과 개수 (T로 던짐). 5·6은 보여 주기만 한다
## - 7~9는 가방(Tab)에서 등록한 무기·방패. 숫자 키나 클릭으로 바꿔 든다 (PlayerSwap)
## 자리: 맨 아래 48px은 키 안내 줄과 도움 표시 버튼 자리라 그 위에 놓는다.
## 칸 안 그림은 임시다. 진짜 그림이 생기면 _draw_gear만 바꾼다 (docs/quickslot_icons.md)

const SLOTS := ["5", "6", "7", "8", "9"]
const CREAM := Color(1, 0.95, 0.8)
const DARK := Color(0.08, 0.06, 0.06)

@export var slot_px: float = 63.0
@export var gap: float = 8.0
## 5·6 묶음과 7~9 묶음 사이
@export var group_gap: float = 24.0
@export var right_margin: float = 24.0
## 화면 아래에서 띄우는 거리 (키 안내 줄 48 + 8)
@export var bottom_margin: float = 56.0

var _frame: Texture2D = load(HudQuickBar.FRAME)
var _frame_on: Texture2D = load(HudQuickBar.FRAME_ON)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(slot_px * 5 + gap * 3 + group_gap, slot_px)
	position = get_viewport_rect().size - size - Vector2(right_margin, bottom_margin)


func _process(_delta: float) -> void:
	queue_redraw()


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _slot_rect(i: int) -> Rect2:
	return Rect2(i * (slot_px + gap) + (group_gap - gap if i >= 2 else 0.0), 0, slot_px, slot_px)


func _entry(slot: String) -> Dictionary:
	match slot:
		"5": return GameState.quick_items.get("5", {})
		"6": return GameState.hand_gear()
	return GameState.gear_at_key(slot)


func _slot_at(at: Vector2) -> String:
	for i in SLOTS.size():
		if _slot_rect(i).has_point(at):
			return SLOTS[i]
	return ""


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var slot := _slot_at(mb.position)
		if slot in PlayerSwap.GEAR_KEYS and _player():
			_player().swap.start(slot)
		accept_event()


func _get_tooltip(at: Vector2) -> String:
	var slot := _slot_at(at)
	var id := str(_entry(slot).get("id", "")) if slot != "" else ""
	if id == "":
		return ""
	var action: String = {"5": "throw", "6": ""}.get(slot, "gear_" + slot)
	return GameData.item_name(id) + ("" if action == "" else " [%s]" % PlayerInteract.key_text(action))


func _draw() -> void:
	var p := _player()
	var font := ThemeDB.fallback_font
	for i in SLOTS.size():
		var slot: String = SLOTS[i]
		var r := _slot_rect(i)
		var e := _entry(slot)
		var id := str(e.get("id", ""))
		draw_texture_rect(_frame_on if slot == "6" else _frame, r, false, Color(1, 1, 1, 0.92))
		if slot == "5":
			var n := int(e.get("count", 0))
			if id != "":
				_draw_stone(r.get_center(), n > 0)
				_label(font, str(n), Vector2(r.end.x - 6 - font.get_string_size(str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, r.end.y - 6), 15)
			_label(font, PlayerInteract.key_text("throw"), r.position + Vector2(6, 17), 14)
			continue
		if id != "":
			_draw_gear(id, r.get_center())
		if slot == "6":
			if p and p.swap and p.swap.is_swapping():
				RadialWipe.draw(self, r.grow(-6), p.swap.progress())
			continue
		_label(font, slot, r.position + Vector2(6, 17), 14)
		if p and p.is_hidden():
			draw_rect(r, Color(0, 0, 0, 0.45))  # 숨어 있는 동안은 못 바꾼다


func _label(font: Font, txt: String, at: Vector2, fs: int) -> void:
	draw_string_outline(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.85))
	draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, CREAM)


# ---------------------------------------------------------------- 임시 그림

func _draw_stone(c: Vector2, has: bool) -> void:
	draw_circle(c, 12, DARK)
	draw_circle(c, 10, Color(0.62, 0.62, 0.64) if has else Color(0.35, 0.35, 0.36))


## 무기 계열(검·도끼·둔기·몽둥이)과 방패를 모양으로, 재료를 색으로 가른다
func _draw_gear(id: String, c: Vector2) -> void:
	var metal := _metal(id)
	var wood := Color(0.5, 0.35, 0.2)
	if GameData.shields.has(id):
		for pair: Array in [[17.0, DARK], [15.0, metal], [5.0, metal.lightened(0.35)]]:
			draw_circle(c, pair[0], pair[1])
		return
	draw_set_transform(c, PI / 4.0)  # 오른쪽 위로 비스듬히 (위쪽이 날·머리)
	match GameData.weapon_type_id(id).get_slice("_", 0):
		"sword":
			_block(Rect2(-3, -23, 6, 33), metal)
			_block(Rect2(-9, 8, 18, 4), wood.darkened(0.2))
			_block(Rect2(-2, 12, 4, 10), wood)
		"axe":
			_block(Rect2(-2, -20, 4, 42), wood)
			_block(Rect2(-13, -19, 9, 15), metal)
			_block(Rect2(4, -19, 9, 15), metal)
		"blunt":
			_block(Rect2(-2, -16, 4, 38), wood)
			_block(Rect2(-12, -22, 24, 12), metal)
		_:
			_block(Rect2(-5, -22, 10, 24), wood)
			_block(Rect2(-3, 2, 6, 20), wood.darkened(0.15))
	draw_set_transform(Vector2.ZERO)


func _block(r: Rect2, col: Color) -> void:
	draw_rect(r.grow(2), DARK)
	draw_rect(r, col)


func _metal(id: String) -> Color:
	for pair: Array in [["rusted", Color(0.6, 0.42, 0.3)], ["bronze", Color(0.72, 0.52, 0.28)], ["wood", Color(0.55, 0.38, 0.22)],
			["mithril", Color(0.6, 0.85, 0.95)], ["silver", Color(0.88, 0.9, 0.95)]]:
		if id.contains(pair[0]):
			return pair[1]
	return Color(0.66, 0.69, 0.74)
