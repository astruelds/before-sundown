class_name SpeechBubble
extends Label
## 머리 위 말풍선 (짧은 혼잣말). 창을 열지 않고 게임도 멈추지 않는다.
## 글자가 한 자씩 찍히고(Typewriter), 다 찍힌 뒤 2.5초 있다가 사라진다 (sfx_cues.json typing.bubble_hold_s).
## 쓰는 법: SpeechBubble.say(테오, "bark_dusk")  → data/dialogue.json의 첫 줄을 머리 위에 몇 초 띄움

var _who: Node2D
var _shout: bool = false
var _voice: String = "teo"
var _style: String = ""
var _type: Typewriter
var _hold: float = 2.5
var _full: String = ""

## 외침이 떠 있는 시간 (초). 보통 말은 다 찍힌 뒤 typing.bubble_hold_s
@export var show_s: float = 3.0
## 머리 위 높이 (발밑 기준 픽셀)
@export var height_px: float = 96.0
## 이보다 긴 말은 줄을 바꾼다 (픽셀)
@export var max_px: float = 480.0


## who 머리 위에 dialogue.json[id]의 첫 줄을 띄운다 (주인공 이름은 TextUtil.fill). line = 몇 번째 줄 (끝을 넘으면 처음부터)
static func say(who: Node2D, id: String, line: int = 0) -> void:
	var data: Dictionary = GameData.dialogue.get(id, {})
	var lines: Array = data.get("lines", [])
	if lines.is_empty():
		return
	var said: Dictionary = lines[line % lines.size()]
	var en := TranslationServer.get_locale().begins_with("en")
	_put(who, TextUtil.fill(str(said.get("en" if en else "ko", ""))), 0.0, false,
		str(said.get("who", data.get("who", ""))), str(said.get("style", "")))


## 말풍선을 차례로 주고받는다: [[테오, "id1"], [핍, "id2"], …]. 앞 말풍선이 사라지면 다음이 뜬다
static func talk(turns: Array) -> void:
	for turn: Array in turns:
		if not is_instance_valid(turn[0]) or not (turn[0] as Node2D).is_inside_tree():
			return
		var who := turn[0] as Node2D
		var tree := who.get_tree()
		say(who, turn[1])
		var mine := who.get_child(-1)
		while is_instance_valid(mine):
			await tree.process_frame


## 기술 외침: 진한 바탕 띠 위 노란 글씨가 seconds초 동안 따라다닌다 (player.json skill_calls.bubble)
static func shout(who: Node2D, text: String, seconds: float) -> void:
	_put(who, text, seconds, true)


static func _put(who: Node2D, text: String, seconds: float, is_shout: bool, voice: String = "teo", style: String = "") -> void:
	# 같은 사람 머리 위에 이미 있으면 바꿔 쓴다
	clear(who)
	var b := SpeechBubble.new()
	b._voice = voice
	b._style = "shout" if is_shout else style
	b._full = text
	b.show_s = seconds
	b._shout = is_shout
	b._who = who
	if who is TownPerson:  # 작은 아이의 말이 옆 어른의 말처럼 보이지 않게 키에 맞춘다
		b.height_px = (who as TownPerson).tall + 30.0
	# 밤 시야 어둠보다 위 층에 그려 밤에도 읽히게 (OverHead와 같은 방법)
	var layer := CanvasLayer.new()
	layer.layer = OverHead.NIGHT_LAYER
	layer.follow_viewport_enabled = true
	layer.set_meta("speech", true)
	layer.add_child(b)
	who.add_child(layer)


## 머리 위에 떠 있는 말풍선을 지운다
static func clear(who: Node2D) -> void:
	for c in who.get_children():
		if c is CanvasLayer and c.has_meta("speech"):
			c.queue_free()


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # 이미 고른 글자를 그대로
	add_theme_font_size_override("font_size", 30 if _style == "shout" else 22)
	add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.16))
	add_theme_constant_override("outline_size", 6)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	z_index = 1  # 같은 층의 키 안내보다 위
	# 짙은 남색 상자 + 얇은 금빛 테두리 (CLAUDE.md UI 모양)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.1, 0.2, 0.85)
	box.border_color = Color(0.85, 0.7, 0.4)
	box.set_border_width_all(1)
	box.set_content_margin_all(6)
	box.content_margin_left = 10
	box.content_margin_right = 10
	if _shout:
		box.bg_color = Color("#1b0e0e", 0.92)
		box.border_color = Color("#1b0e0e")
		add_theme_color_override("font_color", Color("#fff08c"))
	add_theme_stylebox_override("normal", box)
	if _style == "whisper":
		modulate.a = 0.65
	if not _shout and not "\n" in _full:
		_full = _fold(_full)
	_type = Typewriter.new(_full, _voice, _style, not _on_screen())
	visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	text = _type.text
	visible_characters = _type.shown
	_hold = show_s if _shout else float(Typewriter.rules().get("bubble_hold_s", 2.5))
	reset_size()
	_follow()


## 긴 말은 띄어쓰기 자리에서 줄을 바꾼다. 줄 길이가 비슷하게 나눈다
func _fold(said: String) -> String:
	var font := get_theme_font("font")
	var px := get_theme_font_size("font_size")
	var wide := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if wide <= max_px:
		return said
	var each := wide / ceilf(wide / max_px)
	var out := ""
	var row := ""
	for word in said.split(" "):
		if row != "" and font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x >= each * 0.92:
			out += row + "\n"
			row = ""
		row += ("" if row == "" else " ") + word
	return out + row


func _on_screen() -> bool:
	return is_instance_valid(_who) and _view().grow(64.0).has_point(_who.global_position)


## 지금 화면에 보이는 맵 네모
func _view() -> Rect2:
	return get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()


func _process(delta: float) -> void:
	_follow()
	if not _type.is_done():
		_type.advance(delta)
		visible_characters = _type.shown
		return
	_hold -= delta
	if _hold <= 0.0:
		modulate.a -= delta / 0.4
		if modulate.a <= 0.0:
			get_parent().queue_free()


func _follow() -> void:
	if is_instance_valid(_who):
		position = _who.global_position + Vector2(-size.x / 2.0, -height_px - size.y)
		# 맵 끝에서도 글자가 잘리지 않게 화면 안으로 (말하는 사람이 화면에 있을 때만)
		var view := _view()
		if view.has_point(_who.global_position):
			position.x = clampf(position.x, view.position.x + 8.0, maxf(view.position.x + 8.0, view.end.x - size.x - 8.0))
