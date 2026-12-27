class_name HudSkillBar
extends Control
## 기술 칸 3개 (화면 왼쪽 아래, player.json skill_bar). 칸 위에 키 글자(Q E R), 누르거나 칸을 클릭하면 쓴다.
## - 쓴 뒤 대기 시간은 쿨타임식 원형 덮개(RadialWipe). 지금 든 무기로 못 쓰는 기술은 회색
## 배운 기술은 저절로 빈칸에 들어간다. 칸을 바꾸는 기술 탭(K)은 기술이 여럿이 되면 만든다.
## 칸 안 그림은 임시다. 진짜 그림이 생기면 _draw_icon만 바꾼다.

const CREAM := Color(1, 0.95, 0.8)
const DARK := Color(0.08, 0.06, 0.06)

@export var gap: float = 8.0
@export var left_margin: float = 24.0
## 화면 아래에서 띄우는 거리 (장비 퀵슬롯과 같은 줄)
@export var bottom_margin: float = 56.0
## 칸 위 키 글자 자리
@export var key_h: float = 22.0

var _px: float = 64.0
var _frame: Texture2D = load(HudQuickBar.FRAME)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_px = float(GameData.player.get("skill_bar", {}).get("slot_px", 64))
	size = Vector2(_px * 3 + gap * 2, _px + key_h)
	position = Vector2(left_margin, get_viewport_rect().size.y - size.y - bottom_margin)


func _process(_delta: float) -> void:
	queue_redraw()


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _slot_rect(i: int) -> Rect2:
	return Rect2(i * (_px + gap), key_h, _px, _px)


func _slot_at(at: Vector2) -> String:
	for i in PlayerSkills.SLOTS.size():
		if _slot_rect(i).has_point(at):
			return PlayerSkills.SLOTS[i]
	return ""


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var slot := _slot_at(mb.position)
		if slot != "" and _player():
			_player().skills.use_by_click(slot)
		accept_event()


func _get_tooltip(at: Vector2) -> String:
	var slot := _slot_at(at)
	var id := str(GameState.skill_slots.get(slot, ""))
	if id == "":
		return ""
	var text := "%s [%s]\n%s" % [SkillRules.title(id), PlayerInteract.key_text("skill_" + slot), GameData.localized(SkillRules.info(id), "tip")]
	return text if SkillRules.fits_hand(id) else text + "\n" + SkillRules.wrong_gear_text(id)


func _draw() -> void:
	var p := _player()
	var font := ThemeDB.fallback_font
	for i in PlayerSkills.SLOTS.size():
		var slot: String = PlayerSkills.SLOTS[i]
		var r := _slot_rect(i)
		var id := str(GameState.skill_slots.get(slot, ""))
		draw_texture_rect(_frame, r, false, Color(1, 1, 1, 0.92))
		if id != "":
			var ok := SkillRules.fits_hand(id)
			_draw_icon(id, r.get_center(), ok)
			if p and p.skills:
				RadialWipe.draw(self, r.grow(-6), p.skills.wipe_ratio(slot))
			if not ok or (p and p.is_hidden()):
				draw_rect(r.grow(-4), Color(0, 0, 0, 0.4))
		var key := PlayerInteract.key_text("skill_" + slot)
		var at := Vector2(r.get_center().x - font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x / 2.0, key_h - 5)
		draw_string_outline(font, at, key, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 4, Color(0, 0, 0, 0.85))
		draw_string(font, at, key, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, CREAM)


## 임시 그림: 롤링 썬더 = 구르는 둥근 화살표 + 노란 번개, 대쉬 차징 = 방패 + 달리는 줄
func _draw_icon(id: String, c: Vector2, ok: bool) -> void:
	if id == "sk_shield_rush":
		var plate := Color(0.75, 0.52, 0.3) if ok else Color(0.5, 0.5, 0.5)
		for y: float in [-10.0, 0.0, 10.0]:
			draw_line(c + Vector2(-22, y), c + Vector2(-8 - absf(y) * 0.3, y), Color(1.0, 0.95, 0.8) if ok else Color(0.45, 0.45, 0.45), 3.0)
		var sh := PackedVector2Array([Vector2(-5, -17), Vector2(19, -17), Vector2(19, 3), Vector2(7, 18), Vector2(-5, 3)])
		for k in sh.size():
			sh[k] += c
		draw_colored_polygon(sh, plate)
		sh.append(sh[0])
		draw_polyline(sh, DARK, 2.5)
		draw_circle(c + Vector2(7, -4), 4.0, DARK)
		return
	if id == "sk_leap_strike":
		var fire := Color(1.0, 0.6, 0.25) if ok else Color(0.5, 0.5, 0.5)
		for k: float in [-9.0, 0.0, 9.0]:
			draw_line(c + Vector2(-17 + k * 0.6, -19 - k * 0.6), c + Vector2(2 + k * 0.5, 0 - k * 0.5), fire, 4.0)
		draw_circle(c + Vector2(7, 7), 11, DARK)
		draw_circle(c + Vector2(7, 7), 9, Color(1.0, 0.85, 0.4) if ok else Color(0.6, 0.6, 0.6))
		return
	if id == "sk_snare":
		var rope := Color(0.85, 0.7, 0.42) if ok else Color(0.5, 0.5, 0.5)
		draw_arc(c + Vector2(-3, 4), 13, 0, TAU, 24, DARK, 8.0)
		draw_arc(c + Vector2(-3, 4), 13, 0, TAU, 24, rope, 4.0)
		draw_line(c + Vector2(6, -6), c + Vector2(19, -18), DARK, 8.0)
		draw_line(c + Vector2(6, -6), c + Vector2(19, -18), rope, 4.0)
		return
	if id != "sk_rolling_thunder":
		draw_circle(c, 14, Color.GRAY)
		return
	var bolt := Color(1.0, 0.86, 0.25) if ok else Color(0.55, 0.55, 0.55)
	var ring := Color(0.75, 0.85, 1.0) if ok else Color(0.45, 0.45, 0.45)
	draw_arc(c, 20, -0.4, PI * 1.35, 24, DARK, 7.0)
	draw_arc(c, 20, -0.4, PI * 1.35, 24, ring, 3.0)
	var shape := PackedVector2Array([Vector2(3, -17), Vector2(-9, 3), Vector2(-1, 3), Vector2(-4, 17), Vector2(9, -4), Vector2(1, -4), Vector2(7, -17)])
	for k in shape.size():
		shape[k] += c
	draw_colored_polygon(shape, bolt)
	shape.append(shape[0])
	draw_polyline(shape, DARK, 2.0)
