class_name GroundFx
extends Node2D
## 바닥에 까는 표시 하나 (2026-12-17, 소리 물결·망자 시야 부채꼴이 함께 쓴다).
## 셰이더가 3배 픽셀 덩어리마다 색을 정하고, 가장자리는 점 무늬(4x4 디더)로 흐리게 한다.
## 이 노드는 네모(반지름 r)만 그리고, 모양은 셰이더(RING / CONE)가 만든다.
## 낮: 맵의 World(캐릭터들) 바로 앞에 두어 캐릭터 아래·바닥 위에 그려진다.
## 밤: 밤 시야 셰이더(화면 층 5)가 세상을 흑백·어둡게 바꿔 표시가 거의 사라지므로,
##     셰이더 위 화면 층 6(세상 좌표를 따라감)으로 옮긴다. 이때만 캐릭터 위에 옅게 겹친다.

## 공통 셰이더 조각: 3배 픽셀 덩어리, 4x4 디더
const COMMON := """
shader_type canvas_item;
uniform float ps = 3.0;          // 픽셀 덩어리 크기 (화면 픽셀)
uniform vec4 tint : source_color;
uniform float alpha = 0.2;
varying vec2 lp;
void vertex() { lp = VERTEX; }
float bayer(vec2 b) {
	const float m[16] = float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
	int x = int(mod(b.x, 4.0));
	int y = int(mod(b.y, 4.0));
	return (m[y * 4 + x] + 0.5) / 16.0;
}
"""

## 소리 물결: 바닥에 눕힌 타원 고리, 1px 일렁임
const RING := COMMON + """
uniform float radius;            // 지금 반지름 (화면 픽셀, 가로 기준)
uniform float thick = 6.0;       // 고리 두께 (화면 픽셀)
uniform float squash = 0.55;     // 위아래 배율
uniform float wobble = 3.0;      // 일렁임 (화면 픽셀)
uniform float t = 0.0;
void fragment() {
	vec2 blk = floor(lp / ps);
	vec2 q = (blk + 0.5) * ps;
	vec2 e = vec2(q.x, q.y / squash);
	float d = length(e);
	float a = atan(e.y, e.x);
	float r = radius + wobble * 0.5 * (sin(a * 5.0 + t * 7.0) + sin(a * 9.0 - t * 5.0));
	float cov = 1.0 - smoothstep(thick * 0.5, thick * 0.5 + ps * 2.0, abs(d - r));
	COLOR = vec4(tint.rgb, alpha * step(bayer(blk), cov));
}
"""

## 망자 시야: 눈 아래에서 멀어질수록 사라지는 빛 부채꼴. 보이면 끝에서부터 붉게
const CONE := COMMON + """
uniform float radius;            // 보는 거리 (화면 픽셀)
uniform float half_angle;        // 반각 (라디안)
uniform float facing;            // 바라보는 방향 (라디안)
uniform vec4 seen_tint : source_color;
uniform float seen = 0.0;        // 0~1: 붉은빛이 끝에서부터 스며든 정도
uniform float pulse = 1.0;       // '?' 상태의 숨 쉬는 밝기 배율
void fragment() {
	vec2 blk = floor(lp / ps);
	vec2 q = (blk + 0.5) * ps;
	float d = length(q);
	float f = d / radius;
	float da = abs(atan(sin(atan(q.y, q.x) - facing), cos(atan(q.y, q.x) - facing)));
	// 가장자리(옆 두 변·둥근 끝)는 점 무늬로 흐리게
	float edge = (1.0 - smoothstep(half_angle - 0.14, half_angle, da)) * (1.0 - smoothstep(0.82, 1.0, f));
	float on = step(bayer(blk), edge);
	float a = alpha * pulse * (1.0 - f) * on;
	float red = seen > 0.001 ? smoothstep(1.0 - seen, 1.0 - seen + 0.12, f) : 0.0;
	vec3 col = mix(tint.rgb, seen_tint.rgb, red);
	COLOR = vec4(col, min(1.0, a * (1.0 + red * 0.8)));
}
"""

static var _shaders: Dictionary = {}

## 네모 반 크기 (화면 픽셀)
var r: float = 32.0:
	set(v):
		r = v
		queue_redraw()


static func make(kind: String) -> GroundFx:
	if not _shaders.has(kind):
		var s := Shader.new()
		s.code = RING if kind == "ring" else CONE
		_shaders[kind] = s
	var fx := GroundFx.new()
	var m := ShaderMaterial.new()
	m.shader = _shaders[kind]
	fx.material = m
	return fx


func set_param(p: String, v: Variant) -> void:
	(material as ShaderMaterial).set_shader_parameter(p, v)


func _draw() -> void:
	draw_rect(Rect2(-r, -r, r * 2.0, r * 2.0), Color.WHITE)


## 캐릭터 아래·바닥 위에 오도록 맵의 World 노드 바로 앞에 넣는다 (없으면 맨 뒤)
static func put_under_characters(root: Node, n: Node) -> void:
	root.add_child(n)
	var world := root.get_node_or_null("World")
	if world:
		root.move_child(n, world.get_index())


## 낮이면 캐릭터 아래(맵), 밤이면 밤 시야 셰이더 위(화면 층 6)에 있게 옮긴다. 표시 노드가 _process에서 부른다
static func keep_layer(n: Node2D) -> void:
	var root := n.get_tree().current_scene
	if root == null:
		return
	var night := bool(n.get_node("/root/TimeManager").is_night())
	var over := root.get_node_or_null("GroundFxNight") as CanvasLayer
	if night:
		if over == null:
			over = CanvasLayer.new()
			over.name = "GroundFxNight"
			over.layer = 6
			over.follow_viewport_enabled = true  # 카메라를 따라 세상 좌표 그대로
			root.add_child(over)
		if n.get_parent() != over:
			n.reparent(over, false)
	elif n.get_parent() != root:
		n.reparent(root, false)
		var world := root.get_node_or_null("World")
		if world:
			root.move_child(n, world.get_index())
