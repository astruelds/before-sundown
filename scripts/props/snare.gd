class_name Snare
extends Node2D
## 기술 "지옥의 올가미"의 덫 (player.json sk_snare, 임시 그림). 처음 밟은 적 하나를 hold_s 동안 묶고 사라진다.

@export var hold_s: float = 3.0
## 밟는 거리 (픽셀)
@export var radius_px: float = 24.0
## 아무도 안 밟으면 사라지는 시간 (초, 시험값)
@export var last_s: float = 60.0

var _caught: Undead = null
var _left: float = 0.0


static func lay(world: Node, at: Vector2) -> Snare:
	var s := Snare.new()
	s.position = at
	world.add_child(s)
	return s


func _physics_process(delta: float) -> void:
	if _caught:
		_left -= delta
		if _left <= 0.0 or not is_instance_valid(_caught) or _caught.is_dead():
			queue_free()
		return
	last_s -= delta
	if last_s <= 0.0:
		queue_free()
		return
	for n in get_tree().get_nodes_in_group("targetable"):
		var u := n as Undead
		if u and u.state == HitBody.State.STAND and u.global_position.distance_to(global_position) <= radius_px:
			_caught = u
			_left = hold_s
			u.stagger(hold_s)
			NoiseBus.make_noise(global_position, 3.0)
			print("올가미에 걸림: %s %.0f초" % [u.name, hold_s])
			queue_redraw()
			return


func _draw() -> void:
	var rope := Color(0.78, 0.66, 0.42)
	var r := 11.0 if _caught else 18.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, r + 1.5, 0, TAU, 24, Color(0.15, 0.1, 0.06), 6.0)
	draw_arc(Vector2.ZERO, r, 0, TAU, 24, rope, 3.0)
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(r, 0), Vector2(r + 14, -4), rope, 3.0)
