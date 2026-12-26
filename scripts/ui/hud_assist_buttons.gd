class_name HudAssistButtons
extends HBoxContainer
## 도움 표시 버튼 (2026-12-18, player.json assist_view): 화면 아래 키 안내 줄 자리의 오른쪽 끝에 [시야 ON] [소리 ON].
## - 마우스로 눌러 망자 시야 부채꼴(cone)·소리 물결(ring)을 켜고 끈다. 단축키 없음 (focus_mode NONE이라 Space·Enter로도 안 눌림)
## - 값은 설정의 "망자 시야 표시"·"소리 고리 표시"와 같은 것 (Settings.show_vision_cone / show_noise_ring). 누르면 바로 저장
## - 머리 위 알아챔 표시와 발리 냄새 표시는 끄지 않는다
## - 버튼 위에서 누른 클릭은 공격이 아니다 (Player.mouse_on_ui)

## 버튼 id → [Settings 변수 이름, 번역 키]
const TARGETS := {
	"cone": ["show_vision_cone", "HUD_ASSIST_CONE"],
	"ring": ["show_noise_ring", "HUD_ASSIST_RING"],
}

## 키 안내 줄 높이 (game_data.md: 48). 버튼은 이 띠의 세로 가운데에 온다
@export var bar_height: float = 48.0
@export var right_margin: float = 24.0
@export var button_size: Vector2 = Vector2(92, 32)
@export var gap: int = 8
@export var font_size: int = 16
## 꺼졌을 때 흐린 정도
@export var off_alpha: float = 0.45

var _buttons: Dictionary = {}   # id → Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # 버튼 사이 빈틈은 클릭을 막지 않는다
	add_theme_constant_override("separation", gap)
	for d: Dictionary in GameData.player.get("assist_view", {}).get("buttons", []):
		var id := str(d.get("id", ""))
		if TARGETS.has(id):
			_add_button(id)
	# 오른쪽 아래에 붙인다 (anchor = 부모 화면의 어느 자리를 기준으로 삼나, 1 = 오른쪽·아래 끝)
	var w := button_size.x * _buttons.size() + gap * maxi(0, _buttons.size() - 1)
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_right = -right_margin
	offset_left = -right_margin - w
	offset_top = -(bar_height + button_size.y) / 2.0
	offset_bottom = offset_top + button_size.y


func _add_button(id: String) -> void:
	var b := Button.new()
	b.name = "Assist_" + id
	b.custom_minimum_size = button_size
	b.focus_mode = Control.FOCUS_NONE
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # 글자는 아래 _process에서 tr()로 만든다
	b.add_theme_font_size_override("font_size", font_size)
	var cream := Color(1, 0.95, 0.8)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, cream)
	b.add_theme_stylebox_override("normal", _box(Color(0.07, 0.09, 0.18, 0.85), Color(0.72, 0.58, 0.3)))
	b.add_theme_stylebox_override("hover", _box(Color(0.13, 0.16, 0.3, 0.92), Color(1.0, 0.85, 0.5)))
	b.add_theme_stylebox_override("pressed", _box(Color(0.04, 0.05, 0.12, 0.95), Color(1.0, 0.85, 0.5)))
	b.pressed.connect(_toggle.bind(id))  # 시그널: 버튼이 눌리면 _toggle(id)를 부른다
	add_child(b)
	_buttons[id] = b


## 짙은 남색 상자 + 얇은 금빛 테두리
func _box(bg: Color, line: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = line
	s.set_border_width_all(2)
	return s


func _toggle(id: String) -> void:
	var prop: String = TARGETS[id][0]
	Settings.set(prop, not bool(Settings.get(prop)))
	Settings.save_settings()


## 설정 창에서 바꿔도, 언어를 바꿔도 버튼이 따라가게 매 프레임 설정 값을 읽는다
func _process(_delta: float) -> void:
	for id: String in _buttons:
		var b: Button = _buttons[id]
		var on := bool(Settings.get(TARGETS[id][0]))
		var txt := "%s %s" % [tr(TARGETS[id][1]), "ON" if on else "OFF"]
		if b.text != txt:
			b.text = txt
		b.modulate.a = 1.0 if on else off_alpha
