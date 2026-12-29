class_name NightVision
extends CanvasLayer
## 밤 시야 (1-12c, docs/game_data.md "밤의 시야 — 흑백과 빛", player.json night_vision).
## 밤에는 테오를 가운데 둔 동그란 시야가 또렷하다. 가장자리 2.5m는 그라데이션.
## 시야 밖: 바깥 밤은 보라 달빛 (night_vision.moonlight: 밝기 30%, 흑백 + 보라빛 #5a4a7a 35%) → 윤곽만 흐릿하게.
##          어두운 던전·동굴(그룹 "dark_dungeon"에 든 노드가 있는 맵)은 낮에도, 밝기 15% 회색 (moonlight.dark_dungeon_outside).
## - 빛이 없으면 5m, 흑백(푸른 회색). 빛 칸에 빛을 켜면 컬러로 넓어진다 (PlayerLight).
## - 켠 모닥불 같은 다른 불빛 둘레도 컬러로 보인다 (그룹 "light_lure", 최대 8개).
## - 잉크가 함께 있으면 반경 1.5배 (흑백/컬러는 그대로).
## - 반경은 0.3초 동안 부드럽게 바뀌고, 낮밤이 바뀌는 1분 동안 어둠이 서서히 내려온다(걷힌다).
##
## 셰이더: 화면 전체를 덮는 ColorRect가 "지금까지 그려진 화면"(screen texture)을 읽어,
## 점마다 테오와의 거리를 재서 → 시야 안이면 그대로(또는 흑백), 밖이면 흐릿하게 칠한다.

## 시야가 넓어지고 좁아지는 데 걸리는 시간 (초)
@export var radius_change_s: float = 0.3
## 흑백 시야의 색 (회색에 곱한다: 조금 푸르게)
@export var gray_tint: Color = Color(0.78, 0.85, 1.0)
## 빛 없는 흑백 시야의 밝기 (1 = 낮과 같은 밝기의 흑백)
@export var inside_brightness: float = 0.85
## 시야 가운데 = 발밑에서 이만큼 위 (몸통)
@export var center_offset: Vector2 = Vector2(0, -28)

const MAX_LIGHTS := 24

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
uniform vec4 lights[24];         // xy = 다른 불빛 자리, z = 반경 (픽셀)
uniform vec3 moon_tint;         // 달빛 보라
uniform float moon_tint_strength;
uniform float inside_gain;       // 시야 안 흑백 밝기: 밤 하늘색으로 어두워진 만큼 되돌린다 (또렷하게)
uniform float cone_len = 0.0;      // 반사 등잔 부채꼴 길이 (픽셀, 0이면 없음)
uniform float cone_dir = 0.0;      // 부채꼴 방향 (라디안)
uniform float cone_half = 0.5;     // 부채꼴 반각 (라디안)
uniform float moon_gain;        // 시야 밖 밝기 (0이면 완전 검정). 밤 하늘색(CanvasModulate)으로 어두워진 만큼 되돌려 곱한다

void fragment() {
	vec2 px = SCREEN_UV * view_size;
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	// 테오 둘레: 가운데 1, 가장자리 fade 동안 0으로
	float see = 1.0 - smoothstep(radius - fade, radius, distance(px, center));
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 inside = mix(min(vec3(1.0), g * inside_gain * gray_tint), c, color_amount);
	// 다른 불빛 둘레: 컬러로 보인다
	float lit = 0.0;
	for (int i = 0; i < 24; i++) {
		if (i >= light_count) { break; }
		lit = max(lit, 1.0 - smoothstep(max(0.0, lights[i].z - fade), lights[i].z, distance(px, lights[i].xy)));
	}
	// 반사 등잔: 앞쪽 부채꼴은 컬러로 멀리 (옆 두 변·끝은 부드럽게)
	if (cone_len > 0.0) {
		vec2 v = px - center;
		float ang = atan(v.y, v.x) - cone_dir;
		float da = abs(atan(sin(ang), cos(ang)));
		float cs = (1.0 - smoothstep(cone_len - fade, cone_len, length(v))) * (1.0 - smoothstep(cone_half - 0.12, cone_half, da));
		lit = max(lit, cs);
	}
	vec3 moon = mix(vec3(g), moon_tint, moon_tint_strength) * moon_gain;  // 시야 밖: 흑백 + 보라, 어둡게
	vec3 col = mix(moon, mix(inside, c, lit), max(see, lit));
	COLOR = vec4(mix(c, col, strength), 1.0);
}
"""

## 이야기 장면에서 어둠이 이보다 짙어지지 않게 (0 = 어둠 없음, 1 = 보통 밤). 장면이 끝나면 꼭 1로 되돌린다
static var scene_limit: float = 1.0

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


## 밤 하늘색(CanvasModulate)의 밝기. 화면이 이만큼 어두워져 있다
func _sky_lum() -> float:
	var sky: Color = TimeManager.sky_color()
	return maxf(0.05, sky.r * 0.299 + sky.g * 0.587 + sky.b * 0.114)


## 어두운 던전·동굴 맵인가: 맵의 어느 노드든 그룹 "dark_dungeon"에 넣어 두면 (Node > Groups)
func _is_dark_dungeon() -> bool:
	return get_tree().get_first_node_in_group("dark_dungeon") != null


## 지금 어둠의 세기: 밤 1, 낮 0. 바뀌기 전 1분(sky_transition_minutes) 동안 서서히. 어두운 던전은 늘 1
func _strength() -> float:
	if _is_dark_dungeon():
		return 1.0
	var blend_s := float(GameData.player.get("time", {}).get("sky_transition_minutes", 1)) * 60.0
	var k := clampf(1.0 - TimeManager.remaining_s() / blend_s, 0.0, 1.0)
	return 1.0 - k if GameState.is_night else k


func _process(_delta: float) -> void:
	var s := minf(_strength(), scene_limit)
	_rect.visible = s > 0.0
	if not _rect.visible:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		_rect.visible = false
		return
	var nv: Dictionary = GameData.player.get("night_vision", {})
	var light: PlayerLight = player.light
	var radius_m := vision_radius_m(player)
	var color := 1.0 if bool(nv.get("no_light", {}).get("color", false)) else 0.0
	if light and light.vision_radius_m() > 0.0 and light.shows_color():
		color = 1.0  # 빛을 켜면 컬러
	var eye: Dictionary = player.night_eye.effect() if player.night_eye else {}
	_change_to(radius_m * NoiseBus.METER, color)

	var to_screen := player.get_global_transform_with_canvas()
	_mat.set_shader_parameter("view_size", get_viewport().get_visible_rect().size)
	_mat.set_shader_parameter("center", to_screen * center_offset)
	_mat.set_shader_parameter("radius", _radius_px * (light.radius_wobble() if light else 1.0))
	_mat.set_shader_parameter("fade", float(nv.get("edge_fade_m", 1.5)) * NoiseBus.METER)
	_mat.set_shader_parameter("color_amount", _color)
	_mat.set_shader_parameter("gray_tint", Vector3(gray_tint.r, gray_tint.g, gray_tint.b))
	_mat.set_shader_parameter("strength", s)
	# 시야 밖: 달빛 (바깥 밤) / 흐릿한 회색 (어두운 던전)
	var moon: Dictionary = nv.get("moonlight", {})
	var dungeon: Dictionary = moon.get("dark_dungeon_outside", {})
	var gain := float(moon.get("brightness", 0.3))
	var tint_k := float(moon.get("tint_strength", 0.35))
	if _is_dark_dungeon():
		gain = float(dungeon.get("brightness", 0.15))
		tint_k = float(dungeon.get("tint_strength", 0.0))
	elif eye.has("moonlight_brightness"):  # 밤눈 포션
		gain = maxf(gain, float(eye["moonlight_brightness"]))
	# 밤 하늘색이 이미 화면을 어둡게 했으니, 그만큼 나눠서 "원래 밝기의 30%"가 되게
	gain /= _sky_lum()
	var settings := get_node_or_null("/root/Settings")
	if settings and settings.get("brightness") != null:
		gain *= float(settings.get("brightness"))  # 설정 '밝기' (아직 없음, 생기면 저절로 곱해짐)
	_mat.set_shader_parameter("inside_gain", inside_brightness / _sky_lum())
	var tint := Color.html(str(moon.get("tint", "#5a4a7a")))
	_mat.set_shader_parameter("moon_tint", Vector3(tint.r, tint.g, tint.b))
	_mat.set_shader_parameter("moon_tint_strength", tint_k)
	_mat.set_shader_parameter("moon_gain", gain)
	# 반사 등잔: 앞쪽 부채꼴 (잉크와 함께면 +2m)
	var cone_m := light.cone_length_m() if light else 0.0
	if cone_m > 0.0 and GameState.current_companion == "ink":
		cone_m += float(nv.get("companion_ink", {}).get("light_add_m", 2.0))
	_mat.set_shader_parameter("cone_len", cone_m * NoiseBus.METER)
	if cone_m > 0.0:
		_mat.set_shader_parameter("cone_dir", light.beam_dir().angle())
		_mat.set_shader_parameter("cone_half", light.cone_half_rad())
	# 다른 불빛 (켠 모닥불 등. 테오의 빛은 위에서 따로 셈)
	var lights: Array[Vector4] = []
	for n in get_tree().get_nodes_in_group("light_lure"):
		if n is PlayerLight or not n.call("is_lit") or not n.has_method("vision_radius_px"):
			continue
		var p: Vector2 = (n as Node2D).get_global_transform_with_canvas().origin
		var r := float(n.call("vision_radius_px"))
		if not Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).grow(r).has_point(p):
			continue  # 화면 밖을 비추는 불은 세지 않는다 (횃불이 많은 던전)
		lights.append(Vector4(p.x, p.y, r, 0.0))
		if lights.size() >= MAX_LIGHTS:
			break
	while lights.size() < MAX_LIGHTS:
		lights.append(Vector4.ZERO)
	_mat.set_shader_parameter("light_count", lights.filter(func(v): return v.z > 0.0).size())
	_mat.set_shader_parameter("lights", lights)


## 반경·색을 radius_change_s(0.3초) 동안 부드럽게 바꾼다. 처음엔 바로
## 밤 시야 반경 (미터, 2026-12-16 night_vision): 빛 없는 테오 5m = 밤 망자 5m < 잉크 6m < 횃불 11m < 광부의 등잔 12m < 등불 13m
##   - 밤눈 포션: 빛 없는 시야 6m, 잉크와 함께면 8m (흑백 그대로)
##   - 잉크(동료): 빛 없을 때 6m, 빛이 있으면 빛 + 2m
##   - 빛을 켜면 빛(+잉크)과 포션 중 넓은 쪽
static func vision_radius_m(player: Player) -> float:
	var nv: Dictionary = GameData.player.get("night_vision", {})
	var ink: Dictionary = nv.get("companion_ink", {})
	var with_ink := GameState.current_companion == "ink"
	var r := float(nv.get("no_light", {}).get("radius_m", 3.0))
	if with_ink:
		r = maxf(r, float(ink.get("no_light_radius_m", 6.0)))
	var eye: Dictionary = player.night_eye.effect() if player and player.night_eye else {}
	if not eye.is_empty():
		r = maxf(r, float(eye.get("no_light_radius_m", 6.0)))
		if with_ink and bool(eye.get("stacks_with_ink", true)):
			r = maxf(r, float(eye.get("with_ink_radius_m", 8.0)))
	var light: PlayerLight = player.light if player else null
	if light and light.vision_radius_m() > 0.0:
		var lr := light.vision_radius_m() + (float(ink.get("light_add_m", 2.0)) if with_ink else 0.0)
		r = maxf(r, lr)
	return r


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
