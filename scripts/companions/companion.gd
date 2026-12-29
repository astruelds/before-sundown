@tool
class_name Companion
extends TownPerson
## 테오를 따라 걷는 일행 (브람·핍, 임시 색 네모). 테오가 지나온 발자국을 그대로 밟아 벽에 걸리지 않는다.
## 싸우지도 맞지도 않는다 (싸움을 돕는 동료 AI가 생기면 바꿔 끼운다). following을 끄면 그 자리에 선다.

## 테오와 벌리는 거리 (픽셀, 발자국 길이로 잰다)
@export var gap_px: float = 60.0
@export var speed_mps: float = 4.2
@export var following: bool = true

var _trail: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	super._init()
	can_talk = false


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not following:
		_trail.clear()
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	if _trail.is_empty():
		_trail.append(global_position)
	if _trail[-1].distance_to(p.global_position) > 10.0:
		_trail.append(p.global_position)
	var left := 0.0
	for i in range(1, _trail.size()):
		left += _trail[i - 1].distance_to(_trail[i])
	left += global_position.distance_to(_trail[0])
	var pace := maxf(speed_mps * NoiseBus.METER, p.velocity.length())  # 테오가 달리면 함께 달린다
	var step := minf(pace * delta, left - gap_px)
	while step > 0.0 and not _trail.is_empty():
		var d := global_position.distance_to(_trail[0])
		if d > step:
			global_position = global_position.move_toward(_trail[0], step)
			break
		step -= d
		global_position = _trail[0]
		_trail.remove_at(0)


## 따라가기를 멈추고 to까지 곧장 걸어가 선다
func go(to: Vector2) -> Tween:
	following = false
	var t := create_tween()
	t.tween_property(self, "global_position", to, maxf(0.05, global_position.distance_to(to) / (speed_mps * NoiseBus.METER)))
	return t


## 다시 따라간다. through = 먼저 지나갈 자리 (문 가운데처럼)
func resume(through: PackedVector2Array = []) -> void:
	_trail = through.duplicate()
	following = true


## 그 자리로 옮기고 발자국을 새로 시작한다
func place(at: Vector2) -> void:
	_trail.clear()
	global_position = at
