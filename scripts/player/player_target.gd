class_name PlayerTarget
extends Node
## 대상 지정 (1-6). Player 장면의 자식 "Target"으로 붙는다.
## 좌클릭을 망자 몸 위에서 하면 그 망자가 "대상"이 된다 → 발밑에 붉은 원.
## 대상이 무기가 닿는 거리에 들어오면 PlayerAttack이 알아서 그쪽으로 친다 (이동키를 누르면 대상이 풀린다, PlayerClickMove).
## 대상이 쓰러지거나 사라지면, 또는 Esc(cancel)를 누르면 풀린다.
##
## 망자를 클릭했는지 알아내는 법: 마우스 위치를 맵 좌표로 바꾸고(get_global_mouse_position),
## "targetable" 무리의 몸마다 클릭 상자(HitBody.get_click_rect) 안에 그 점이 있는지 본다.
## 여럿이 겹치면 화면 앞쪽(발밑이 더 아래 = Y Sort에서 앞에 그려지는 것)을 고른다.

signal target_changed(target: HitBody)

var target: HitBody = null

var _player: Player
var _marker: TargetMarker


func _ready() -> void:
	_player = get_parent() as Player


func has_target() -> bool:
	return is_instance_valid(target) and not target.is_dead()


## 마우스 아래의 지정할 수 있는 몸. 없으면 null.
func pick_at_mouse() -> HitBody:
	return pick_at(_player.get_global_mouse_position())


## 맵 좌표 point 아래의 지정할 수 있는 몸. 없으면 null.
func pick_at(point: Vector2) -> HitBody:
	var best: HitBody = null
	for body: HitBody in get_tree().get_nodes_in_group("targetable"):
		if body.is_dead() or not body.contains_click(point):
			continue
		if best == null or body.global_position.y > best.global_position.y:
			best = body
	return best


## point에서 slack 픽셀 안의 몸. 정확히 누른 몸이 먼저, 없으면 가장 가까운 몸
func pick_near(point: Vector2, slack: float) -> HitBody:
	var best := pick_at(point)
	if best:
		return best
	var best_d := INF
	for body: HitBody in get_tree().get_nodes_in_group("targetable"):
		if body.is_dead():
			continue
		var r := body.get_click_rect()
		r.position += body.global_position
		var d := point.distance_to(point.clamp(r.position, r.end))
		if d <= slack and d < best_d:
			best = body
			best_d = d
	return best


func set_target(body: HitBody) -> void:
	if body == target:
		return
	_remove_marker()
	target = body
	if is_instance_valid(target):
		_marker = TargetMarker.new()
		target.add_child(_marker)
	target_changed.emit(target)


func clear_target() -> void:
	set_target(null)


func _remove_marker() -> void:
	if is_instance_valid(_marker):
		_marker.queue_free()
	_marker = null


func _physics_process(_delta: float) -> void:
	# 대상이 쓰러지거나(낮엔 곧 사라짐) 없어지면 풀린다
	if target != null and not has_target():
		clear_target()
	# Esc: 지금은 창이 없으니 바로 대상 풀기 (창이 생기면 "창 닫기 → 대상 풀기 → 설정" 순서)
	if Input.is_action_just_pressed("cancel") and target != null:
		clear_target()
