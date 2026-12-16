class_name ThrownStone
extends Node2D
## 던진 돌 (2026-12-16, throwables.json throw_stone.lure). PlayerThrow가 만든다.
## 테오 손에서 떨어질 자리까지 포물선으로 날아간다. 가는 길에 벽·큰 물건(1번 층)이 있으면 그 앞에 떨어진다.
## 떨어지면: 그 자리에서 소리(낮 5m·밤 12m, 쇠·항아리에 맞으면 1.5배) → 들은 망자가 와서 5초 두리번.
## 망자 몸 가까이(0.6m)에 떨어지면 그 망자를 맞혀 작은 피해(damage)와 비틀거림. 땅에 닿은 돌은 보랏빛 연기와 함께 사라진다(오염).

var from: Vector2
var to: Vector2
var item: Dictionary = {}
var flight_s: float = 0.4
var _t: float = 0.0
var _landed: bool = false
var _fade: float = 0.0


func _ready() -> void:
	z_index = 5
	global_position = from


func _process(delta: float) -> void:
	if _landed:
		_fade += delta
		if _fade > 0.5:
			queue_free()
		queue_redraw()
		return
	_t = minf(1.0, _t + delta / flight_s)
	global_position = from.lerp(to, _t)
	queue_redraw()
	if _t >= 1.0:
		_land()


func _draw() -> void:
	if _landed:
		# 보랏빛 연기 (오염되어 사라짐)
		var a := 0.5 * (1.0 - _fade / 0.5)
		draw_circle(Vector2(0, -4 - _fade * 16), 5 + _fade * 10, Color(0.55, 0.35, 0.75, a))
		return
	var h := sin(_t * PI) * minf(48.0, from.distance_to(to) * 0.3)  # 포물선 높이
	draw_circle(Vector2.ZERO, 3, Color(0, 0, 0, 0.3))  # 그림자
	draw_circle(Vector2(0, -h), 4, Color(0.16, 0.12, 0.09))
	draw_circle(Vector2(0, -h), 3, Color(0.62, 0.6, 0.56))


func _land() -> void:
	_landed = true
	var lure: Dictionary = item.get("lure", {})
	var night := TimeManager.is_night()
	var meters := float(lure.get("noise_m", {}).get("night" if night else "day", item.get("noise_m", 6)))
	# 쇠·항아리에 맞았나: 떨어진 자리 둘레 0.5m의 물건 재질
	var mat := _material_near(to)
	var loud_list: Array = GameData.player.get("noise_m", {}).get("bump", {}).get("loud_materials", ["metal", "pottery", "bucket", "bottle"])
	if mat in loud_list:
		meters *= float(lure.get("loud_on_metal_mult", 1.5))
	# 망자를 맞혔나 (몸 가까이 떨어짐)
	for body in get_tree().get_nodes_in_group("targetable"):
		var u := body as Undead
		if u and u.state == HitBody.State.STAND and u.global_position.distance_to(to) <= 0.6 * NoiseBus.METER:
			u.take_stone_hit(float(item.get("damage", 4)), to)
			break
	print("돌 떨어짐: %s %.1fm%s" % [to.round(), meters, " (%s, 쨍그랑)" % mat if mat in loud_list else ""])
	NoiseBus.make_lure(to, meters, float(lure.get("undead_go_and_search_s", 5)), from)


func _material_near(at: Vector2) -> String:
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = 0.5 * NoiseBus.METER
	q.shape = c
	q.transform = Transform2D(0, at)
	q.collision_mask = 1 | 32
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 8):
		var n: Object = hit.get("collider")
		if n != null and "material_kind" in n and str(n.get("material_kind")) != "":
			return str(n.get("material_kind"))
	return ""
