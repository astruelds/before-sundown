@tool
class_name NoisyFloor
extends Node2D
## 소리 나는 바닥 (2026-12-16, player.json noise_m.floor). 마른 나뭇가지·깨진 그릇·빈 병·깨진 유리·자갈·물웅덩이.
## - 이 노드의 위치 = 바닥 조각 묶음의 왼쪽 위. cells = 깔린 칸(32px) 목록. 빈 칸은 소리가 안 나니 골라 밟는다
## - 테오가 깔린 칸 위에서 움직이면(멈춰 있으면 안 남) 소리: 종류마다 낮·밤 거리, 달리면 2배, 살금 걸으면 40%
## - 같은 칸은 0.5초에 한 번만 (same_tile_cooldown_s), 살금 걸으면 한 걸음(약 0.83초)에 한 번
## - 밤 흑백 시야에서도 보이게 밝은 점을 몇 개 찍는다 (show_ko)
## 시험 맵 만들기(script 모드)에서도 쓰므로 Autoload는 이름 대신 /root/에서 찾는다.

const T := 32.0
const GROUP := "noisy_floor"

## twigs / crockery / bottles / glass / gravel / puddle
@export var floor_type: String = "twigs":
	set(v): floor_type = v; queue_redraw()
## 깔린 칸 (이 노드 기준 칸 좌표)
@export var cells: Array[Vector2i] = []:
	set(v): cells = v; queue_redraw()

var _cool: Dictionary = {}   # 칸 → 남은 시간


func _enter_tree() -> void:
	add_to_group(GROUP)


## 이 맵 자리가 깔린 칸인가 (발소리 고르기)
func has_at(at: Vector2) -> bool:
	return cells.has(Vector2i(((at - global_position) / T).floor()))


func _auto(n: String) -> Node:
	return get_node_or_null("/root/" + n)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for c in _cool.keys():
		_cool[c] -= delta
		if _cool[c] <= 0.0:
			_cool.erase(c)
	var p := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if p == null or p.velocity.length() < 1.0:
		return
	var local := p.global_position - global_position + Vector2(0, -2)  # 발밑
	var cell := Vector2i(floori(local.x / T), floori(local.y / T))
	if not cells.has(cell) or _cool.has(cell):
		return
	var rules: Dictionary = _auto("GameData").player.get("noise_m", {}).get("floor", {})
	var steps: Node = p.get("steps")
	# 같은 칸은 0.5초에 한 번. 살금 걸음은 걸음이 느려 한 걸음(약 0.83초)에 한 번
	var gap := float(rules.get("same_tile_cooldown_s", 0.5))
	if steps and steps.get("is_sneaking"):
		gap = maxf(gap, float(steps.get("step_interval_s")) / 0.6)
	_cool[cell] = gap
	var kind: Dictionary = rules.get("types", {}).get(floor_type, {})
	var meters := float(kind.get("night" if _auto("TimeManager").is_night() else "day", 2.0))
	var how := ""
	if steps and steps.get("is_sprinting"):
		meters *= float(rules.get("sprint_mult", 2.0))
		how = " 달리기"
	elif steps and steps.get("is_sneaking"):
		meters *= float(_auto("GameData").player.get("sneak", {}).get("floor_noise_mult", 0.4))
		how = " 살금"
	print("바닥 소리: %s '%s'%s %.1fm" % [kind.get("ko", floor_type), kind.get("sound_ko", ""), how, meters])
	_auto("NoiseBus").make_noise(p.global_position, meters)


## 칸 안의 작은 조각들. 칸마다 같은 모양이 나오게 칸 좌표로 씨앗을 정한다
func _draw() -> void:
	for c in cells:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector2i(c.x * 7919, c.y * 104729)) + hash(floor_type)
		var o := Vector2(c) * T
		match floor_type:
			"twigs":
				for i in 5:
					var a := o + Vector2(rng.randf_range(4, 28), rng.randf_range(6, 28))
					var b := a + Vector2.RIGHT.rotated(rng.randf_range(-PI, PI)) * rng.randf_range(7, 13)
					draw_line(a, b, Color(0.36, 0.25, 0.14), 2.0)
				for i in 3:
					draw_circle(o + Vector2(rng.randf_range(5, 27), rng.randf_range(5, 27)), 2.5, Color(0.6, 0.42, 0.18))
			"crockery":
				for i in 4:
					var p := o + Vector2(rng.randf_range(5, 27), rng.randf_range(7, 27))
					draw_colored_polygon(PackedVector2Array([p, p + Vector2(6, 1), p + Vector2(2, 5)]), Color(0.7, 0.45, 0.3))
			"bottles":
				for i in 3:
					var p := o + Vector2(rng.randf_range(6, 24), rng.randf_range(10, 26))
					draw_set_transform(p, rng.randf_range(-1.4, 1.4))
					draw_rect(Rect2(-3, -6, 6, 11), Color(0.25, 0.45, 0.3))
					draw_rect(Rect2(-1.5, -9, 3, 3), Color(0.25, 0.45, 0.3))
					draw_set_transform(Vector2.ZERO)
			"glass":
				for i in 5:
					var p := o + Vector2(rng.randf_range(4, 28), rng.randf_range(4, 28))
					draw_colored_polygon(PackedVector2Array([p, p + Vector2(4, 2), p + Vector2(1, 5)]), Color(0.7, 0.85, 0.9, 0.8))
			"gravel":
				for i in 9:
					draw_circle(o + Vector2(rng.randf_range(3, 29), rng.randf_range(3, 29)), rng.randf_range(1.5, 3.0), Color(0.5, 0.48, 0.45))
			"puddle":
				draw_set_transform(o + Vector2(16, 17), 0.0, Vector2(1.0, 0.55))
				draw_circle(Vector2.ZERO, 14, Color(0.25, 0.35, 0.5, 0.75))
				draw_set_transform(Vector2.ZERO)
		# 밤에도 보이는 밝은 점 (반짝임)
		for i in 2:
			var sp := o + Vector2(rng.randf_range(6, 26), rng.randf_range(6, 26))
			draw_rect(Rect2(sp, Vector2(2, 2)), Color(0.95, 0.93, 0.85))
