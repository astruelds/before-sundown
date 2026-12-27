class_name WaterHand
extends Node2D
## 물속 망자의 손 (8장 둑길). 물가 가까이(reach_m) 오면 물이 일렁인 뒤(warn_s) 발목을 잡는다. 둑길 가운데로 걸으면 안전하다.
## 잡히면 작은 피해를 입고 hold_s초 걸음을 멈춘다. 구르기 무적 중이거나 멀어지면 헛손질.

## 아래 숫자는 모두 시험값
@export var reach_m: float = 1.1
@export var warn_s: float = 0.6
@export var hold_s: float = 0.7
@export var rest_s: float = 3.0
@export var damage: float = 8.0

var grabs: int = 0
var _warn: float = -1.0
var _rest: float = 0.0
var _show: float = 0.0
var _held: Player


func _near(p: Player, more: float = 0.0) -> bool:
	return global_position.distance_to(p.global_position) <= (reach_m + more) * NoiseBus.METER


func _physics_process(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	_show = maxf(0.0, _show - delta)
	if _held and _show <= 0.0:
		if _held.pose == "climb":
			_held.pose = ""
			_held.queue_redraw()
		_held = null
	queue_redraw()
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.health.is_down():
		_warn = -1.0
		return
	if _warn < 0.0:
		if _rest <= 0.0 and p.pose == "" and _near(p):
			_warn = warn_s
		return
	_warn -= delta
	if _warn > 0.0:
		return
	_warn = -1.0
	_rest = rest_s
	_show = hold_s
	if p.pose != "" or not _near(p, 0.2) or p.dodge.is_rolling():
		return
	grabs += 1
	var hb := p.get_node("Hurtbox") as Hurtbox
	hb.take_hit({"damage": damage, "dir": (global_position - p.global_position).normalized(), "from": global_position, "step": 1, "crit": false,
		"grade": "normal", "push_m": 0.0, "knockdown": false, "attacker": null, "unblockable": true, "hit_point": p.global_position})
	if not p.health.is_down():
		p.pose = "climb"
		p.velocity = Vector2.ZERO
		_held = p


func _draw() -> void:
	if _warn > 0.0:
		var k := 1.0 - _warn / warn_s
		for i in 2:
			draw_arc(Vector2.ZERO, 8.0 + 16.0 * fmod(k * 2.0 + i * 0.5, 1.0), 0, TAU, 20, Color(0.8, 0.92, 0.95, 0.9), 2.0)
	if _show > 0.0:
		var to := Vector2.UP * 26.0
		if _held:
			to = (_held.global_position - global_position).limit_length(40.0)
		draw_line(Vector2.ZERO, to, Color(0.15, 0.2, 0.18), 9.0)
		draw_line(Vector2.ZERO, to, Color(0.45, 0.58, 0.5), 6.0)
		draw_circle(to, 6.0, Color(0.45, 0.58, 0.5))
