class_name PoisonCloud
extends Node2D
## 독구름 (9장 보스가 터졌을 때, 임시 그림). 안에 서 있으면 독이 계속 다시 걸린다.
## 가운데에서 테오까지 벽·기둥이 가로막으면 걸리지 않는다 (기둥 뒤에 숨기).

var radius_px: float = 200.0
var poison_s: float = 4.0
var _life: float = 5.0
var _age: float = 0.0


static func burst(parent: Node2D, at: Vector2, radius: float, seconds: float, poison: float) -> PoisonCloud:
	var c := PoisonCloud.new()
	c.radius_px = radius
	c._life = seconds
	c.poison_s = poison
	c.position = at
	c.z_index = 3
	c.add_to_group("poison_cloud")
	parent.add_child(c)
	return c


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= _life:
		queue_free()
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.health.is_down() or p.global_position.distance_to(global_position) > radius_px * _grow():
		return
	if p.dodge.is_invincible():
		return
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -4), p.global_position + Vector2(0, -4), 1)
	if get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		p.poison.infect(poison_s)


func _grow() -> float:
	return clampf(_age / 0.35, 0.0, 1.0)


func _draw() -> void:
	var a := clampf((_life - _age) / 1.0, 0.0, 1.0)
	for i in 14:
		var ang := i * 2.4 + _age * (0.25 if i % 2 == 0 else -0.2)
		var d := radius_px * _grow() * sqrt(fmod(i * 0.618, 1.0)) * 0.8
		draw_circle(Vector2.from_angle(ang) * d * Vector2(1.0, 0.8), radius_px * 0.34 * _grow(), Color(0.45, 0.62, 0.25, 0.13 * a))
	draw_arc(Vector2.ZERO, radius_px * _grow(), 0, TAU, 48, Color(0.6, 0.8, 0.35, 0.3 * a), 3.0)
