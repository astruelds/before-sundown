class_name SpeechBubble
extends Label
## 머리 위 말풍선 (짧은 혼잣말). 창을 열지 않고 게임도 멈추지 않는다.
## 쓰는 법: SpeechBubble.say(테오, "bark_dusk")  → data/dialogue.json의 첫 줄을 머리 위에 몇 초 띄움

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
	var text: String = TextUtil.fill(str(lines[0].get("en" if en else "ko", "")))
	# 같은 사람 머리 위에 이미 있으면 바꿔 쓴다
	for c in who.get_children():
		if c is SpeechBubble:
			c.queue_free()
	var b := SpeechBubble.new()
	b.text = text
	who.add_child(b)


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # 이미 고른 글자를 그대로
	add_theme_font_size_override("font_size", 22)
	add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.16))
	add_theme_constant_override("outline_size", 6)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	z_index = OverHead.Z_TEXT
	# 짙은 남색 상자 + 얇은 금빛 테두리 (CLAUDE.md UI 모양)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.1, 0.2, 0.85)
	box.border_color = Color(0.85, 0.7, 0.4)
	box.set_border_width_all(1)
	box.set_content_margin_all(6)
	box.content_margin_left = 10
	box.content_margin_right = 10
	add_theme_stylebox_override("normal", box)
	reset_size()
	position = Vector2(-size.x / 2.0, -height_px - size.y)
	var t := create_tween()
	t.tween_interval(show_s)
	t.tween_property(self, "modulate:a", 0.0, 0.4)
	t.tween_callback(queue_free)
