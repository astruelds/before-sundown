class_name HurtEdge
extends TextureRect
## 테오가 다친 순간 화면 가장자리가 붉어졌다가 옅어진다 (극본 점검판 "효과음과 빛 효과"). 숫자는 data/fx.json hurt_edge.
## 많이 다칠수록 진하다. 설정 "번쩍임"을 따르고, 끄면 안 보인다.
## GradientTexture2D = 가운데에서 바깥으로 색이 바뀌는 그림을 코드로 만든 것.

const GROUP := "hurt_edge"

var _left: float = 0.0
var _strength: float = 0.0


static func flash(tree: SceneTree, lost_ratio: float) -> void:
	var edge := tree.get_first_node_in_group(GROUP) as HurtEdge
	if edge and lost_ratio > 0.0:
		edge._start(lost_ratio)


func _rule() -> Dictionary:
	return GameData.fx.get("hurt_edge", {})


func _ready() -> void:
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	var grad := Gradient.new()
	var red := Color(str(_rule().get("color", "#c01818")))
	grad.set_color(0, Color(red, 0.0))
	grad.set_color(1, red)
	grad.set_offset(0, 0.62)  # 가운데는 비워 싸움이 가려지지 않게
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 1.0)
	tex.width = 256
	tex.height = 144
	texture = tex
	visible = false


func _start(lost_ratio: float) -> void:
	var span: Array = _rule().get("alpha", [0.35, 0.8])
	var k := clampf(lost_ratio * 100.0 / float(_rule().get("full_at_pct", 20.0)), 0.0, 1.0)
	_strength = lerpf(float(span[0]), float(span[1]), k) * HitFeel.flash_mult()
	_left = float(_rule().get("time_s", 0.5))
	modulate.a = _strength
	visible = _strength > 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	modulate.a = _strength * clampf(_left / float(_rule().get("time_s", 0.5)), 0.0, 1.0)
	visible = _left > 0.0
