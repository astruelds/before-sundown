@tool
class_name FieldUndead
extends Undead
## 밭 속의 망자 (8장 옥수수밭, data/terrain.json field_undead_postures). 서 있음 / 앉아 있음 / 누워 있음.
## 앉거나 누운 망자는 가까이(3m·2m)서 테오가 다가오거나 소리가 나면 1초에 걸쳐 일어나 그쪽을 살핀다. 그 1초가 피할 틈이다.
## 알아채기 전에 뒤에서 치면 한 번에 쓰러진다 (ambush_kill).

@export_enum("standing", "sitting", "lying") var posture: String = "standing"

var _rise_left: float = -1.0
var _woke_at: Vector2


func _ready() -> void:
	super._ready()
	ambush_kill = true


func _rule() -> Dictionary:
	return GameData.terrain.get("field_undead_postures", {})


func is_resting() -> bool:
	return posture != "standing"


func _wake(at: Vector2) -> void:
	if _rise_left < 0.0 and is_resting() and state == State.STAND:
		_woke_at = at
		_rise_left = float(_rule().get("rise_s", 1.0))
		SpeechBubble.say(self, "bark_rustle")


func _on_noise(at: Vector2, radius_px: float) -> void:
	if not is_resting():
		super._on_noise(at, radius_px)
	elif global_position.distance_to(at) <= radius_px:
		_wake(at)


func hear(at: Vector2, look_s: float) -> void:
	if is_resting():
		_wake(at)
	else:
		super.hear(at, look_s)


func _act(delta: float) -> void:
	if not is_resting():
		super._act(delta)
		return
	_find_player()
	velocity = Vector2.ZERO
	if _rise_left >= 0.0:
		_rise_left -= delta
		if _rise_left < 0.0:
			posture = "standing"
			super.hear(_woke_at, heard_look_s)
			queue_redraw()
		return
	var p := _player as Player
	if p == null or p.is_hidden() or (p.health and p.health.is_down()):
		return
	var near := float(_rule().get(posture, {}).get("wake_m", 2))
	if p.steps and p.steps.is_crouched:
		near *= 0.5  # 앉아 살금 걸으면 절반까지 다가갈 수 있다 (시험값)
	if global_position.distance_to(p.global_position) <= near * NoiseBus.METER:
		_wake(p.global_position)


func _on_hit(info: Dictionary) -> void:
	posture = "standing"
	super._on_hit(info)


func awareness() -> String:
	return "heard" if is_resting() and _rise_left >= 0.0 and state == State.STAND else super.awareness()


func _draw_shape(white: float, dark: float) -> void:
	if state == State.STAND and is_resting() and _rise_left < 0.0:
		if posture == "lying":
			draw_rect(Rect2(-26, -14, 46, 13), body_color.darkened(0.25))
			draw_circle(Vector2(25, -8), 8, Color(0.6, 0.66, 0.52))
		else:
			draw_rect(Rect2(-14, -26, 28, 26), body_color.darkened(0.15))
			draw_circle(Vector2(0, -32), 10, Color(0.6, 0.66, 0.52))
		return
	super._draw_shape(white, dark)
