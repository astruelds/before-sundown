class_name WallLadder
extends Interactable
## 교회 뒷담 넘기 (4장). 담 안쪽과 바깥쪽에 하나씩 놓고 서로를 other로 잇는다.
## G = 종지기가 사다리를 내려 준다 → 테오가 담을 넘어 반대쪽에 내려서면 다시 끌어올린다 (그래서 평소엔 사다리가 안 보인다).
## 넘는 동안은 망자가 테오를 때리지 못한다 (담 위).

signal crossed(ladder: WallLadder)

@export var other_path: NodePath
## 넘는 데 걸리는 시간 (초, 시험값)
@export var climb_s: float = 1.6
## 담 위 높이 (픽셀, 이 노드에서 위로)
@export var wall_top_px: float = 46.0

var _busy: bool = false


func _init() -> void:
	kind = "ladder"
	label_key = "PROMPT_WALL_LADDER"
	prompt_offset = Vector2(0, -84)


func _on_interact(player: Player) -> void:
	var other := get_node_or_null(other_path) as WallLadder
	if other == null or _busy or player.pose != "":
		return
	_busy = true
	player.pose = "climb"
	if player.steps:
		player.steps.set_crouched(false)
	player.velocity = Vector2.ZERO
	player.set_elevated(wall_top_px)
	player.queue_redraw()
	queue_redraw()
	var top := Vector2(global_position.x, minf(global_position.y, other.global_position.y) - 12.0)
	var t := create_tween()
	t.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(player, "global_position", global_position, 0.1)
	t.tween_property(player, "global_position", top, climb_s / 2.0)
	t.tween_property(player, "global_position", other.global_position, climb_s / 2.0)
	t.tween_callback(func():
		_busy = false
		player.pose = ""
		player.set_elevated(0.0)
		player.queue_redraw()
		queue_redraw()
		crossed.emit(self))


func _draw() -> void:
	if not _busy:
		return
	for x: float in [-8.0, 8.0]:
		draw_line(Vector2(x, 0), Vector2(x, -wall_top_px - 14), Color(0.62, 0.45, 0.26), 3.0)
	for i in 5:
		draw_line(Vector2(-8, -8 - i * 11), Vector2(8, -8 - i * 11), Color(0.7, 0.53, 0.34), 3.0)
