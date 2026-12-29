@tool
class_name OilTorch
extends Skylight
## 벽 속 기름 관으로 이어진 옛 수도사들의 횃불 (5장 고대 무기고, 2026-12-29). 관은 눈에 보이지 않는다.
## 입구 화로(OilBrazier)를 켜면 같은 관의 횃불이 하나씩 '확' 켜지고, 한 번 켜지면 꺼지지 않는다.
## 천장 빛(Skylight)처럼 둘레를 컬러로 밝히지만 낮·밤을 가리지 않고, 망자를 부르지도 않는다.

@export var pipe: String = "main"      # 이어진 관 이름 (같은 이름끼리 함께 켜진다)

var burning: bool = false
var strength: float = 1.0: set = _set_strength   # 1 = 보통. 해의 자물쇠의 여덟째 돌이 놓이면 약해진다
var _flare: float = 0.0                # 막 켜졌을 때의 큰 불꽃
var _glow: PointLight2D


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	add_to_group("oil_torch")
	_glow = PointLight2D.new()
	_glow.texture = _round_light()
	_glow.color = Color(1.0, 0.66, 0.32)
	_glow.position = Vector2(0, -40)
	_glow.enabled = false
	add_child(_glow)


## 흰 둥근 빛 그림 (지름 256픽셀)
static func _round_light() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 256
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


## 불을 켠다. quiet = 이미 켜 둔 방에 다시 들어왔을 때 (소리와 '확' 없이)
func light_up(quiet: bool = false) -> void:
	if burning:
		return
	burning = true
	_glow.enabled = true
	if not quiet:
		SfxCue.play(get_parent(), global_position, "oil_torch")
		_flare = 1.0
		create_tween().tween_property(self, "_flare", 0.0, 0.45)


func _set_strength(v: float) -> void:
	strength = v


func is_lit() -> bool:
	return burning


func vision_radius_px() -> float:
	return radius_m * NoiseBus.METER * strength * (1.0 + 0.25 * _flare)


func _process(_delta: float) -> void:
	if not burning or Engine.is_editor_hint():
		return
	_glow.texture_scale = vision_radius_px() / 128.0
	_glow.energy = (0.35 + 0.03 * sin(Time.get_ticks_msec() / 90.0 + position.x)) * strength + 0.5 * _flare
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(0, -8), Vector2(0, -32), Color(0.35, 0.24, 0.16), 5.0)
	draw_rect(Rect2(-7, -36, 14, 6), Color(0.3, 0.29, 0.3))
	if not burning:
		return
	var k := strength * (1.0 + 0.9 * _flare)
	var sway := sin(Time.get_ticks_msec() / 110.0 + position.x) * 2.0
	draw_colored_polygon(PackedVector2Array([Vector2(-7, -36), Vector2(sway, -36 - 24 * k), Vector2(7, -36)]), Color(1.0, 0.5, 0.15))
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -36), Vector2(sway * 0.6, -36 - 14 * k), Vector2(4, -36)]), Color(1.0, 0.88, 0.5))
