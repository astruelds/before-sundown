class_name Arrow
extends Node2D
## 사냥꾼 망자의 화살 (7장). 곧게 날아가 테오에게 맞거나, 벽·나무(1번 층)에 박혀 사라진다. 막기·패링·구르기는 보통 공격과 같다.

@export var speed_mps: float = 9.0
@export var range_m: float = 10.0

var dir: Vector2 = Vector2.RIGHT
var damage: float = 5.0
var target: Hurtbox
var shooter: Node2D
var _gone: float = 0.0


func _physics_process(delta: float) -> void:
	var step := dir * speed_mps * NoiseBus.METER * delta
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1)
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		queue_free()
		return
	global_position += step
	_gone += step.length()
	if _gone > range_m * NoiseBus.METER:
		queue_free()
		return
	if is_instance_valid(target) and global_position.distance_to(target.get_center()) <= target.radius + 4.0:
		target.take_hit({"damage": damage, "dir": dir, "from": global_position - dir * 40.0, "step": 1, "crit": false, "grade": "normal",
			"push_m": 0.0, "knockdown": false, "attacker": shooter if is_instance_valid(shooter) else null, "hit_point": global_position})
		queue_free()


func _draw() -> void:
	draw_line(-dir * 14.0, dir * 10.0, Color(0.15, 0.1, 0.06), 4.0)
	draw_line(-dir * 14.0, dir * 10.0, Color(0.8, 0.7, 0.5), 2.0)
	draw_circle(dir * 11.0, 2.5, Color(0.7, 0.7, 0.75))
