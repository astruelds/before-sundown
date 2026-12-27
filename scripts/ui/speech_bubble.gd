class_name SpeechBubble
extends Label
## 머리 위 말풍선 (짧은 혼잣말). 창을 열지 않고 게임도 멈추지 않는다.
## 쓰는 법: SpeechBubble.say(테오, "bark_dusk")  → data/dialogue.json의 첫 줄을 머리 위에 몇 초 띄움

var _who: Node2D
var _shout: bool = false

## 떠 있는 시간 (초)
@export var show_s: float = 3.0
## 머리 위 높이 (발밑 기준 픽셀)
@export var height_px: float = 96.0


## who 머리 위에 dialogue.json[id]의 첫 줄을 띄운다 (주인공 이름은 TextUtil.fill)
static func say(who: Node2D, id: String) -> void:
	var data: Dictionary = GameData.dialogue.get(id, {})
	var lines: Array = data.get("lines", [])
	if lines.is_empty():
		return
	var en := TranslationServer.get_locale().begins_with("en")
	_put(who, TextUtil.fill(str(lines[0].get("en" if en else "ko", ""))), 3.0, false)


## 기술 외침: 진한 바탕 띠 위 노란 글씨가 seconds초 동안 따라다닌다 (player.json skill_calls.bubble)
static func shout(who: Node2D, text: String, seconds: float) -> void:
	_put(who, text, seconds, true)


static func _put(who: Node2D, text: String, seconds: float, is_shout: bool) -> void:
	# 같은 사람 머리 위에 이미 있으면 바꿔 쓴다
	clear(who)
	var b := SpeechBubble.new()
	b.text = text
	b.show_s = seconds
	b._shout = is_shout
	b._who = who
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
	add_theme_font_size_override("font_size", 22)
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
	reset_size()
	_follow()
	var t := create_tween()
	t.tween_interval(show_s)
	t.tween_property(self, "modulate:a", 0.0, 0.4)
	t.tween_callback(get_parent().queue_free)


func _process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	if is_instance_valid(_who):
		position = _who.global_position + Vector2(-size.x / 2.0, -height_px - size.y)
		# 맵 끝에서도 글자가 잘리지 않게 화면 안으로 (말하는 사람이 화면에 있을 때만)
		var view: Rect2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
		if view.has_point(_who.global_position):
			position.x = clampf(position.x, view.position.x + 8.0, maxf(view.position.x + 8.0, view.end.x - size.x - 8.0))
