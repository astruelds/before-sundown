class_name HudStatus
extends Control
## 화면 왼쪽 위 "테오의 상태" (2026-12-06 왼쪽 위로 옮김, docs/game_data.md "화면 배치 한눈에").
## 팔각형 얼굴 · HP 빨간 막대(숫자) · 그 바로 아래 얇은 노란 기운 막대 · 빵(공복률) 막대 · 레벨 칸 + 경험치 막대(끝에 SP 선물상자 칸).
## 그림 조각과 자리표: assets/ui/hud_status/ (layout.json, 원본 344x108 좌표). 화면에는 1.5배.
## 남색 바탕만 70% 진하기(player.json hud.background_alpha.status_panel), 막대·테두리·아이콘은 불투명.

const DIR := "res://assets/ui/hud_status/"
## 바탕판의 남색 (이 색인 칸만 반투명하게 만든다)
const NAVY := Color8(20, 24, 44)

## 화면 배율 (layout.json: 원본 344x108 → 1.5배 516x162)
@export var ui_scale: float = 1.5
## 화면 왼쪽 위에서 떨어진 거리 (픽셀)
@export var margin: Vector2 = Vector2(24, 24)
## 빵 막대가 이 아래면 주황, warn 아래면 빨갛게 깜빡 (player.json hunger.hud)
@export var blink_hz: float = 2.0
## 기운 막대 자리 (원본 좌표: HP 막대 바로 아래 남색 줄, 2026-12-16 vitals stamina.separate_bar)
@export var vigor_rect: Rect2 = Rect2(145, 33, 182, 3)
## 기운 막대 빈 칸 색 / 배고파서 못 쓰는 칸 색
@export var vigor_track: Color = Color(0.05, 0.05, 0.09)
@export var vigor_locked: Color = Color(0.32, 0.12, 0.1)

var _layout: Dictionary = {}
var _frame: Texture2D
var _face: Texture2D
var _heart: Texture2D
var _bread: Texture2D
var _gift: Texture2D
var _hp_label: Label
var _level_label: Label
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := FileAccess.open(DIR + "layout.json", FileAccess.READ)
	_layout = JSON.parse_string(f.get_as_text()) if f else {}
	_frame = load(DIR + "status_frame.png")
	_face = load(DIR + "face_teo.png")
	_heart = load(DIR + "icon_heart.png")
	_bread = load(DIR + "icon_bread.png")
	_gift = load(DIR + "icon_gift.png")
	position = margin
	scale = Vector2(ui_scale, ui_scale)
	size = _frame.get_size()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# 남색 바탕만 반투명: 그림을 그릴 때 그 색인 칸의 투명도만 바꾸는 작은 셰이더
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec4 navy : source_color;
uniform float navy_alpha = 0.7;
void fragment() {
	vec4 c = COLOR;  // 여기 COLOR = 그림 색 × 노드 색 (이미 곱해져 있다)
	if (distance(c.rgb, navy.rgb) < 0.01) { c.a *= navy_alpha; }
	COLOR = c;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("navy", NAVY)
	mat.set_shader_parameter("navy_alpha",
		float(GameData.player.get("hud", {}).get("background_alpha", {}).get("status_panel", 0.7)))
	material = mat

	# 글자: HP 숫자(막대 왼쪽에서 8px), 레벨 숫자(레벨 칸 가운데). 화면 크기로 또렷하게 보이게 배율을 되돌린다
	_hp_label = _make_label(Color(1.0, 0.94, 0.9))
	_level_label = _make_label(Color(1.0, 0.925, 0.667))


func _make_label(color: Color) -> Label:
	var l := Label.new()
	l.scale = Vector2.ONE / ui_scale
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_font_size_override("font_size", 18)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	# HP 숫자: 막대 안쪽 왼쪽에서 8px, 세로 가운데
	var hp: Dictionary = _layout.get("bars_inner", {}).get("hp", {})
	_hp_label.text = "%d / %d" % [ceili(GameState.energy), roundi(GameState.energy_max)]
	_hp_label.reset_size()
	_hp_label.position = Vector2(float(hp.get("x", 0)) + 8.0,
		float(hp.get("y", 0)) + float(hp.get("h", 0)) / 2.0 - _hp_label.size.y / ui_scale / 2.0)
	var lv: Dictionary = _layout.get("level_text_center", {})
	_level_label.text = str(GameState.level)
	_level_label.reset_size()
	_level_label.position = Vector2(float(lv.get("x", 0)), float(lv.get("y", 0))) - _level_label.size / ui_scale / 2.0


func _draw() -> void:
	draw_texture(_frame, Vector2.ZERO)
	_draw_piece(_face, "face")
	_draw_piece(_heart, "icon_heart")
	_draw_piece(_bread, "icon_bread")

	var bars: Dictionary = _layout.get("bars_inner", {})
	# HP
	_draw_bar(bars.get("hp", {}), GameState.energy / maxf(1.0, GameState.energy_max), _hp_color(bars))
	# 빵(공복률): 30% 이하 주황, 10% 이하 빨갛게 깜빡
	var hud: Dictionary = GameData.player.get("hunger", {}).get("hud", {})
	var hunger_max := float(GameData.player.get("hunger", {}).get("max", 100))
	var h := GameState.hunger
	var col := Color(bars.get("hunger", {}).get("fill", "#de9630"))
	if h <= float(hud.get("warn_at", 10)):
		col = Color(0.85, 0.12, 0.1) if int(_time * blink_hz * 2.0) % 2 == 0 else col.darkened(0.4)
	elif h <= float(hud.get("low_at", 30)):
		col = Color(0.95, 0.5, 0.1)
	_draw_bar(bars.get("hunger", {}), h / hunger_max, col)
	# 기운 (HP 아래 얇은 노란 막대): 빈 칸 → 배고파 줄어든 칸(붉은 갈색) → 지금 기운(노랑)
	var st: Dictionary = GameData.player.get("vitals_2026_12_08", {}).get("stamina", {})
	var bar_max := float(st.get("separate_bar", {}).get("max", 100))
	var player := get_tree().get_first_node_in_group("player") as Player
	var top := player.stamina.vigor_max() if player and player.stamina else bar_max
	draw_rect(vigor_rect, vigor_track)
	if top < bar_max:
		var lock_x := vigor_rect.position.x + floorf(vigor_rect.size.x * top / bar_max)
		draw_rect(Rect2(lock_x, vigor_rect.position.y, vigor_rect.end.x - lock_x, vigor_rect.size.y), vigor_locked)
	var vr := {"x": vigor_rect.position.x, "y": vigor_rect.position.y, "w": vigor_rect.size.x, "h": vigor_rect.size.y}
	_draw_bar(vr, GameState.vigor / bar_max, Color(st.get("separate_bar", {}).get("color", "#e8c84a")))
	# 경험치
	_draw_bar(bars.get("xp", {}), float(GameState.xp) / maxf(1.0, float(GameState.xp_to_next())), Color(bars.get("xp", {}).get("fill", "#ecd678")))
	# SP 선물상자 (경험치 줄 끝 칸). 상자가 날아가는 연출은 경험치를 만들 때(2-x) 붙인다
	_draw_piece(_gift, "icon_gift")


## HP 줄 색: 중독이면 보라 (player.json poison.color)
func _hp_color(bars: Dictionary) -> Color:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and p.poison and p.poison.is_poisoned():
		return PlayerPoison.color()
	return Color(bars.get("hp", {}).get("fill", "#c82824"))


func _draw_piece(tex: Texture2D, key: String) -> void:
	var p: Dictionary = _layout.get(key, {})
	draw_texture(tex, Vector2(float(p.get("x", 0)), float(p.get("y", 0))))


func _draw_bar(r: Dictionary, ratio: float, color: Color) -> void:
	var w := floorf(float(r.get("w", 0)) * clampf(ratio, 0.0, 1.0))
	if w <= 0.0:
		return
	draw_rect(Rect2(float(r.get("x", 0)), float(r.get("y", 0)), w, float(r.get("h", 0))), color)
	# 윗줄을 한 단계 밝게 (도트 막대 느낌)
	draw_rect(Rect2(float(r.get("x", 0)), float(r.get("y", 0)), w, 1.0), color.lightened(0.3))
