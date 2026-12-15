class_name NightVision
extends CanvasLayer
## 밤 시야 (1-12c, docs/game_data.md "밤의 시야 — 흑백과 빛", player.json night_vision).
## 밤에는 테오를 가운데 둔 동그란 시야만 보인다. 가장자리 1.5m는 그라데이션, 그 밖은 검정.
## - 빛이 없으면 3m, 흑백(푸른 회색). 빛 칸에 빛을 켜면 컬러로 넓어진다 (PlayerLight).
## - 켠 모닥불 같은 다른 불빛 둘레도 컬러로 보인다 (그룹 "light_lure", 최대 8개).
## - 잉크가 함께 있으면 반경 1.5배 (흑백/컬러는 그대로).
## - 반경은 0.3초 동안 부드럽게 바뀌고, 낮밤이 바뀌는 1분 동안 어둠이 서서히 내려온다(걷힌다).
##
## 셰이더: 화면 전체를 덮는 ColorRect가 "지금까지 그려진 화면"(screen texture)을 읽어,
## 점마다 테오와의 거리를 재서 → 시야 안이면 그대로(또는 흑백), 밖이면 검게 칠한다.

## 시야가 넓어지고 좁아지는 데 걸리는 시간 (초)
@export var radius_change_s: float = 0.3
## 흑백 시야의 색 (회색에 곱한다: 조금 푸르게)
@export var gray_tint: Color = Color(0.78, 0.85, 1.0)
## 시야 가운데 = 발밑에서 이만큼 위 (몸통)
@export var center_offset: Vector2 = Vector2(0, -28)

const MAX_LIGHTS := 8

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 view_size;
uniform vec2 center;            // 테오 (화면 픽셀)
uniform float radius;           // 시야 반경 (픽셀)
uniform float fade;             // 가장자리 그라데이션 폭 (픽셀)
uniform float color_amount;     // 0 = 흑백, 1 = 컬러
uniform vec3 gray_tint;
uniform float strength;         // 0 = 낮(효과 없음), 1 = 밤
uniform int light_count;
uniform vec4 lights[8];         // xy = 다른 불빛 자리, z = 반경 (픽셀)

void fragment() {
	vec2 px = SCREEN_UV * view_size;
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	// 테오 둘레: 가운데 1, 가장자리 fade 동안 0으로
	float see = 1.0 - smoothstep(radius - fade, radius, distance(px, center));
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 inside = mix(g * gray_tint, c, color_amount);
	// 다른 불빛 둘레: 컬러로 보인다
	float lit = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= light_count) { break; }
		lit = max(lit, 1.0 - smoothstep(lights[i].z - fade, lights[i].z, distance(px, lights[i].xy)));
	}
	vec3 col = mix(inside, c, lit) * max(see, lit);
	COLOR = vec4(mix(c, col, strength), 1.0);
}
"""

var _rect: ColorRect
var _mat: ShaderMaterial
var _radius_px: float = 0.0
var _color: float = 0.0
var _target_radius: float = -1.0
var _target_color: float = -1.0
var _tween: Tween


func _ready() -> void:
	layer = 5  # 세상(0) 위, HUD(10) 아래
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect.material = _mat
	add_child(_rect)


## 지금 어둠의 세기: 밤 1, 낮 0. 바뀌기 전 1분(sky_transition_minutes) 동안 서서히
func _strength() -> float:
	var blend_s := float(GameData.player.get("time", {}).get("sky_transition_minutes", 1)) * 60.0
	var k := clampf(1.0 - TimeManager.remaining_s() / blend_s, 0.0, 1.0)
	return 1.0 - k if GameState.is_night else k


func _process(_delta: float) -> void:
	var s := _strength()
	_rect.visible = s > 0.0
	if not _rect.visible:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		_rect.visible = false
		return
	var nv: Dictionary = GameData.player.get("night_vision", {})
	var light: PlayerLight = player.light
	var radius_m := float(nv.get("no_light", {}).get("radius_m", 3.0))
	var color := 1.0 if bool(nv.get("no_light", {}).get("color", false)) else 0.0
	if light and light.vision_radius_m() > 0.0:
		radius_m = light.vision_radius_m()
		color = 1.0 if light.shows_color() else 0.0
	# 잉크의 밤눈: 반경만 1.5배
	var ink: Dictionary = nv.get("companion_ink", {})
	if GameState.current_companion == "ink":
		radius_m *= float(ink.get("multiplier", 1.5))
	_change_to(radius_m * NoiseBus.METER, color)

	var to_screen := player.get_global_transform_with_canvas()
	_mat.set_shader_parameter("view_size", get_viewport().get_visible_rect().size)
	_mat.set_shader_parameter("center", to_screen * center_offset)
	_mat.set_shader_parameter("radius", _radius_px)
	_mat.set_shader_parameter("fade", float(nv.get("edge_fade_m", 1.5)) * NoiseBus.METER)
	_mat.set_shader_parameter("color_amount", _color)
	_mat.set_shader_parameter("gray_tint", Vector3(gray_tint.r, gray_tint.g, gray_tint.b))
	_mat.set_shader_parameter("strength", s)
	# 다른 불빛 (켠 모닥불 등. 테오의 빛은 위에서 따로 셈)
	var lights: Array[Vector4] = []
	for n in get_tree().get_nodes_in_group("light_lure"):
		if n is PlayerLight or not n.call("is_lit") or not n.has_method("vision_radius_px"):
			continue
		var p: Vector2 = (n as Node2D).get_global_transform_with_canvas().origin
		lights.append(Vector4(p.x, p.y, float(n.call("vision_radius_px")), 0.0))
		if lights.size() >= MAX_LIGHTS:
			break
	while lights.size() < MAX_LIGHTS:
		lights.append(Vector4.ZERO)
	_mat.set_shader_parameter("light_count", lights.filter(func(v): return v.z > 0.0).size())
	_mat.set_shader_parameter("lights", lights)


## 반경·색을 radius_change_s(0.3초) 동안 부드럽게 바꾼다. 처음엔 바로
func _change_to(radius_px: float, color: float) -> void:
	if is_equal_approx(radius_px, _target_radius) and is_equal_approx(color, _target_color):
		return
	var first := _target_radius < 0.0
	_target_radius = radius_px
	_target_color = color
	if _tween:
		_tween.kill()
	if first:
		_radius_px = radius_px
		_color = color
		return
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "_radius_px", radius_px, radius_change_s)
	_tween.tween_property(self, "_color", color, radius_change_s)
