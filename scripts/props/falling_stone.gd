class_name FallingStone
extends Node2D
## 천장에서 떨어지는 작은 돌 (임시 그림). 바닥에 그림자가 먼저 커지고 → 돌이 떨어지고 → 부서져 사라진다.
## 떨어지는 순간 그림자 안에 서 있으면 다친다. 위에서 오니 막을 수 없고, 구르기 무적은 통한다. 위치 = 떨어질 자리.

var warn_s: float = 1.0        # 그림자가 보이는 시간
var fall_s: float = 0.25       # 그 가운데 돌이 내려오는 마지막 시간
var radius_px: float = 18.0
var damage: float = 8.0
var from: HitBody

var _t: float = 0.0
var _landed: bool = false


func _ready() -> void:
	add_to_group("falling_stone")


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not _landed and _t >= warn_s:
		_landed = true
		_land()
	if _t >= warn_s + 0.8:
		queue_free()


func _land() -> void:
	HitFeel.spawn_impact(get_parent(), global_position + Vector2(0, -6), "normal", 1)
	SfxCue.play(get_parent() as Node2D, global_position, "boss_bronze_stone_land")
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.health.is_down() or p.global_position.distance_to(global_position) > radius_px + 6.0:
		return
	var hb := p.get_node("Hurtbox") as Hurtbox
	var dir := (p.global_position - global_position).normalized()
	hb.take_hit({"damage": damage, "dir": dir if dir != Vector2.ZERO else Vector2.DOWN, "from": global_position, "step": 1, "crit": false,
		"grade": "normal", "push_m": 0.0, "knockdown": false, "attacker": from, "unblockable": true, "hit_point": hb.get_center()})


func _draw() -> void:
	var stone := Color(0.5, 0.45, 0.41)
	var line := Color(0.13, 0.11, 0.1)
	if not _landed:
		var k := clampf(_t / warn_s, 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, radius_px * (0.45 + 0.55 * k), Color(0.05, 0.03, 0.03, 0.3 + 0.4 * k))
		draw_arc(Vector2.ZERO, radius_px, 0, TAU, 24, Color(0.95, 0.3, 0.15, 0.7), 2.0)
		draw_set_transform(Vector2.ZERO)
		var left := (warn_s - _t) / fall_s
		if left < 1.0:
			var at := Vector2(0, -12 - 260.0 * left)
			draw_circle(at, 13, line)
			draw_circle(at, 11, stone)
		return
	var out := clampf((_t - warn_s) / 0.8, 0.0, 1.0)
	for i in 6:  # 부서진 조각
		var d := Vector2.from_angle(TAU * i / 6.0 + 0.4) * Vector2(1.0, 0.6)
		draw_circle(d * (6.0 + 18.0 * minf(1.0, out * 3.0)) + Vector2(0, -3), 5.0 - i % 3, Color(stone, 1.0 - out))
