@tool
class_name DrainLever
extends Interactable
## 배수 손잡이 (9장 보스 방, 임시 그림). 물이 차 있을 때 G를 누른 채 hold_s초 돌린다. 도중에 떼거나 맞으면 처음부터.
## 돌리는 동안 테오는 움직이지 못하고 무방비다.

signal turned

@export var hold_s: float = 2.0

var is_turned: bool = false
var _by: Player = null
var _done: float = 0.0


func _init() -> void:
	kind = "gear"
	label_key = "PROMPT_TURN_LEVER"
	prompt_offset = Vector2(0, -78)


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	enabled = false
	OverHead.attach(self, _draw_bar)


## 물이 차오르기 시작했다: 이제 돌릴 수 있다
func arm() -> void:
	is_turned = false
	enabled = true
	queue_redraw()


func disarm() -> void:
	_let_go()
	enabled = false
	is_turned = false
	queue_redraw()


func _on_interact(player: Player) -> void:
	if _by:
		return
	_by = player
	_done = 0.0
	player.pose = "climb"
	player.velocity = Vector2.ZERO


func _let_go() -> void:
	if _by and _by.pose == "climb":
		_by.pose = ""
		_by.queue_redraw()
	_by = null
	_done = 0.0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _by == null:
		return
	if not Input.is_action_pressed("interact") or _by.health.is_pushed() or _by.health.is_down() or _by.pose != "climb":
		_let_go()
		return
	_done += delta
	queue_redraw()
	if _done >= hold_s:
		_let_go()
		is_turned = true
		enabled = false
		SfxCue.play(get_parent(), global_position, "drain_lever")
		turned.emit()


func _draw_bar(c: CanvasItem) -> void:
	if _by:
		c.draw_rect(Rect2(-24, -74, 48, 7), Color(0.08, 0.08, 0.14, 0.85))
		c.draw_rect(Rect2(-23, -73, 46 * _done / hold_s, 5), Color(0.95, 0.82, 0.5))


func _draw() -> void:
	var line := Color(0.12, 0.1, 0.1)
	draw_rect(Rect2(-5, -30, 10, 30), Color(0.34, 0.33, 0.35))
	var c := Vector2(0, -42)
	var turn := (PI / 2.0 if is_turned else 0.0) + _done * 2.6
	draw_arc(c, 17, 0, TAU, 28, line, 8.0)
	draw_arc(c, 17, 0, TAU, 28, Color(0.72, 0.34, 0.26) if not is_turned else Color(0.45, 0.5, 0.46), 5.0)
	for k in 4:
		draw_line(c, c + Vector2.from_angle(turn + PI / 4.0 + PI / 2.0 * k) * 17.0, Color(0.6, 0.58, 0.55), 3.0)
