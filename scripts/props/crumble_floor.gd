@tool
class_name CrumbleFloor
extends Node2D
## 꺼지는 바닥 (5장): 금이 간 돌바닥. 테오가 가운데로 들어서면 금이 번지다가 무너져 아래로 떨어진다 → fell 신호.
## 위치 = 바닥 가운데. 떨어진 뒤 어디로 갈지는 맵이 정한다.

signal fell

@export var radius_px: Vector2 = Vector2(120, 80):
	set(v): radius_px = v; queue_redraw()
## 이만큼 안쪽으로 들어와야 무너진다 (반지름의 비율)
@export_range(0.2, 1.0, 0.05) var trigger_ratio: float = 0.55
## 금이 번지는 시간 / 떨어지는 시간 (초, 시험값)
@export var crack_s: float = 1.1
@export var fall_s: float = 0.7

var crack: float = 0.0      # 0 = 처음 금, 1 = 다 번짐
var hole: float = 0.0       # 0 = 멀쩡, 1 = 뻥 뚫림
var _busy: bool = false


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _busy:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.pose != "" or p.dodge.is_rolling() or (p.health and p.health.is_down()):
		return
	if ((p.global_position - global_position) / (radius_px * trigger_ratio)).length() < 1.0:
		_collapse(p)


func _collapse(p: Player) -> void:
	_busy = true
	p.pose = "climb"  # 못 움직이고 공격도 못 한다
	p.velocity = Vector2.ZERO
	NoiseBus.make_noise(global_position, 8.0)
	HitFeel.shake_camera(get_tree(), HitFeel.grade("normal"))
	var t := create_tween()
	t.tween_method(func(v: float):
		crack = v
		queue_redraw(), 0.0, 1.0, crack_s)
	await t.finished
	HitFeel.shake_camera(get_tree(), HitFeel.grade("crit"))
	t = create_tween().set_parallel()
	t.tween_method(func(v: float):
		hole = v
		queue_redraw(), 0.0, 1.0, fall_s * 0.5)
	t.tween_property(p, "scale", Vector2(0.35, 0.35), fall_s).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(p, "modulate:a", 0.0, fall_s).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await t.finished
	fell.emit()


## 테오를 처음 모습으로 되돌린다 (다음 자리로 옮긴 뒤 부른다)
func release(p: Player) -> void:
	p.scale = Vector2.ONE
	p.modulate.a = 1.0
	p.pose = ""
	p.queue_redraw()


## 바닥을 처음으로 (시험용: 아래층을 만들기 전까지 다시 떨어져 볼 수 있게)
func reset() -> void:
	crack = 0.0
	hole = 0.0
	_busy = false
	queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var rim := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		rim.append(Vector2(cos(a) * radius_px.x, sin(a) * radius_px.y) * rng.randf_range(0.86, 1.05))
	draw_colored_polygon(rim, Color(0.3, 0.26, 0.23))
	var line := Color(0.08, 0.06, 0.06)
	for i in 11:
		var a := TAU * i / 11.0 + rng.randf_range(-0.2, 0.2)
		var at := Vector2.ZERO
		var pts := PackedVector2Array([at])
		for s in 4:
			at += Vector2(cos(a) * radius_px.x, sin(a) * radius_px.y) * 0.24 * rng.randf_range(0.8, 1.1) + Vector2(rng.randf_range(-8, 8), rng.randf_range(-6, 6))
			pts.append(at)
		var n := 2 + int(round(crack * 3.0))
		draw_polyline(pts.slice(0, n), line, 1.5 + crack * 2.5)
	if hole > 0.0:
		var pit := PackedVector2Array()
		for v in rim:
			pit.append(v * hole)
		draw_colored_polygon(pit, Color(0.02, 0.02, 0.03))
		pit.append(pit[0])
		draw_polyline(pit, Color(0.4, 0.35, 0.3), 3.0)
