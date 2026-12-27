@tool
class_name HunterUndead
extends Undead
## 사냥꾼 망자 (7장, undead.json veil_hunter, 임시 색 네모). 활을 쏜다: 보이면 멈춰 서서 당기고(예고) 화살 하나.
## 화살은 막기·방패로 막고, 구르기로 피한다. 몸은 Undead 그대로라 밤에는 성물로만 끝난다.

## 화살이 닿는 거리 (미터, 시험값)
@export var bow_m: float = 7.0

signal fell


static func make(at: Vector2) -> HunterUndead:
	var n := (load("res://scenes/undead/undead.tscn") as PackedScene).instantiate() as Node
	n.set_script(load("res://scripts/undead/hunter_undead.gd"))
	var u := n as HunterUndead
	u.kind = "veil_hunter"
	u.body_color = Color(0.4, 0.5, 0.34)
	u.position = at
	return u


func _init() -> void:
	windup_s = 1.0
	recover_s = 1.4


func _ready() -> void:
	super._ready()
	attack_range_m = bow_m


## 밤에는 눈이 나쁘지만(5m) 활이 닿는 거리까지는 본다
func _apply_time_rules(_night: bool = false) -> void:
	super._apply_time_rules(_night)
	sight_px = maxf(sight_px, (bow_m + 1.0) * NoiseBus.METER)


func _try_hit_player() -> void:
	if not is_instance_valid(_player_hurtbox):
		return
	var a := Arrow.new()
	a.shooter = self
	a.target = _player_hurtbox
	a.damage = damage
	a.dir = (_player_hurtbox.get_center() - _center()).normalized()
	a.position = global_position + Vector2(0, -28) + a.dir * 16.0
	get_parent().add_child(a)


func _on_dead_process(delta: float) -> void:
	if not _will_revive and not _coins_dropped:
		fell.emit()
	super._on_dead_process(delta)


func _draw_shape(white: float, dark: float) -> void:
	super._draw_shape(white, dark)
	if state != State.STAND:
		return
	var c := Vector2(0, -30) + _facing * 14.0
	var a := _facing.angle()
	draw_arc(c, 16, a - 1.2, a + 1.2, 12, Color(0.45, 0.3, 0.16), 3.0)
	if ai == AI.WINDUP:
		draw_line(c - _facing * 10.0, c + _facing * 18.0, Color(0.9, 0.88, 0.8), 2.0)
