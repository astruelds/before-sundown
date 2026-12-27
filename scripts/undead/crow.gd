@tool
class_name Crow
extends Bat
## 변이 까마귀 (8장 둑길, 임시 그림). 말뚝에 앉아 있다가 테오가 다가오면 떼로 날아올라 내리꽂는다 (움직임은 Bat 그대로).
##   막으면 땅에 떨어진다(on_block.down_s) → 그때 친다. 패링하면 더 오래 떨어지고 한 방에 잡힌다 (undead.json beast_crow)

## 이만큼 다가오면 날아오른다 (미터, 시험값)
@export var wake_m: float = 6.0

var _down_left: float = 0.0


func _act(delta: float) -> void:
	if _down_left > 0.0:
		_down_left -= delta
		velocity = Vector2.ZERO
		queue_redraw()
		if _down_left <= 0.0:
			_circle()
		return
	super._act(delta)
	if fly == F.ROOST and _player and global_position.distance_to(_player.global_position) <= wake_m * NoiseBus.METER:
		get_tree().call_group("flock_" + flock, "wake", _player.global_position)


func _fall(rule: String) -> void:
	_down_left = float((_data.get(rule, {}) as Dictionary).get("down_s", 1.5))
	velocity = Vector2.ZERO
	_set_ai(AI.CHASE)
	_enter(F.CIRCLE, 1.0)
	print("%s: 땅에 떨어짐 %.1f초" % [name, _down_left])


func _bite() -> void:
	var was := _bit
	var p := _player as Player
	var blocking := p != null and p.block != null and p.block.is_blocking()
	super._bite()
	if _bit and not was and blocking and _down_left <= 0.0:
		_fall("on_block")


func _on_staggered() -> void:  # 패링당했다
	hp = minf(hp, 1.0)
	_fall("on_parry")


func _on_hit(info: Dictionary) -> void:
	var left := _down_left
	super._on_hit(info)
	_down_left = left


func is_fallen() -> bool:
	return _down_left > 0.0


func _draw_shape(white: float, dark: float) -> void:
	var col := body_color
	if fly == F.AIM:
		col = Color(0.95, 0.85, 0.3)
	elif fly == F.DIVE:
		col = Color(0.8, 0.2, 0.2)
	col = col.darkened(dark).lerp(Color.WHITE, white)
	var line := Color(0.85, 0.8, 0.9, 0.5)
	if state == State.STAND:
		draw_circle(Vector2(0, -2), 7.0, Color(0, 0, 0, 0.25))
	var t := Time.get_ticks_msec() / 1000.0 + float(get_instance_id() % 97)
	var grounded := _down_left > 0.0 or state != State.STAND
	var c := Vector2(0, -8) if grounded else Vector2(0, -34 + sin(t * 9.0) * 3.0)
	if fly == F.ROOST and state == State.STAND:
		c = Vector2(0, -44)
		draw_rect(Rect2(-4, -38, 8, 38), Color(0.4, 0.29, 0.18))  # 앉아 있는 말뚝
	else:
		var flap := 4.0 if grounded else sin(t * 24.0) * 9.0
		for s: float in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 4, -3), c + Vector2(s * 25, -5 - flap), c + Vector2(s * 19, 4), c + Vector2(s * 4, 5)]), col.darkened(0.15))
	draw_circle(c, 8.0, line)
	draw_circle(c, 7.0, col)
	var f := 1.0 if _facing.x >= 0.0 else -1.0
	draw_circle(c + Vector2(f * 6, -6), 5.0, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(f * 10, -8), c + Vector2(f * 18, -5), c + Vector2(f * 10, -4)]), Color(0.75, 0.6, 0.3))
	draw_rect(Rect2(c + Vector2(f * 7 - 1, -8), Vector2(2, 2)), Color(1.0, 0.2, 0.15))
