class_name Pickpocket
extends CharacterBody2D
## 장터 소매치기 (9장 부 퀘스트 B09 "리나의 주머니", 임시 색 네모, 회색 두건). 싸우지 않고 달아나기만 한다.
## 좌판 사이를 어슬렁거리다 테오가 가까이 오면 달아난다 (앉아서 살금 다가가면 늦게 알아챈다). 붙잡으면(catch_m) caught.
## 수치는 quests.json B09 thief

signal caught

## 돌아다니는 자리 (맵 좌표)
var spots: PackedVector2Array = PackedVector2Array()

var _speed: float = 147.0
var _notice: float = 144.0
var _catch: float = 32.0
var _goal: Vector2
var _run: bool = false
var _calm_left: float = 0.0
var _stuck: float = 0.0
var _done: bool = false


func _ready() -> void:
	var r: Dictionary = GameData.get_quest("B09").get("thief", {})
	_speed = float(r.get("speed_mps", 4.6)) * NoiseBus.METER
	_notice = float(r.get("notice_m", 4.5)) * NoiseBus.METER
	_catch = float(r.get("catch_m", 1.0)) * NoiseBus.METER
	motion_mode = MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = 1 | 32 | WaterArea.LAYER
	var s := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(16, 10)
	s.shape = box
	s.position = Vector2(0, -5)
	add_child(s)
	_goal = global_position
	OverHead.attach_text(self, func(c: CanvasItem):
		if _run:
			c.draw_string_outline(ThemeDB.fallback_font, Vector2(-5, -72), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 8, Color(0.08, 0.08, 0.12))
			c.draw_string(ThemeDB.fallback_font, Vector2(-5, -72), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0, 0.85, 0.3)))


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or _done:
		return
	var d := global_position.distance_to(p.global_position)
	if d <= _catch and p.pose == "":
		_done = true
		_run = false
		velocity = Vector2.ZERO
		caught.emit()
		return
	var notice := _notice * (0.5 if p.steps.is_crouched else 1.0)
	if d <= notice and p.pose == "":
		if not _run:
			_run = true
			_flee_from(p.global_position)
		_calm_left = 2.0
	elif _run:
		_calm_left -= delta
		_run = _calm_left > 0.0
	if global_position.distance_to(_goal) < 14.0 or _stuck > 0.35:
		_stuck = 0.0
		if _run:
			_flee_from(p.global_position)
		elif randf() < delta * 0.7 or _stuck > 0.0:
			_goal = spots[randi() % spots.size()]
	var to := _goal - global_position
	velocity = to.normalized() * _speed * (1.0 if _run else 0.28) if to.length() > 6.0 else Vector2.ZERO
	var want := velocity.length()
	move_and_slide()
	if want > 1.0 and get_real_velocity().length() < want * 0.3:
		_stuck += delta
	queue_redraw()


## 테오에게서 가장 멀어지는 자리로. 테오 쪽으로 가로질러 가지 않는다
func _flee_from(at: Vector2) -> void:
	var best := -INF
	for s in spots:
		if s.distance_to(global_position) < 40.0:
			continue
		var toward := (s - global_position).normalized().dot((at - global_position).normalized())
		var score := s.distance_to(at) - 0.45 * s.distance_to(global_position) - maxf(0.0, toward) * 400.0 + randf() * 50.0
		if score > best:
			best = score
			_goal = s


func _draw() -> void:
	var line := Color(0.12, 0.1, 0.1)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.34))
	draw_circle(Vector2.ZERO, 12, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-10, -36, 20, 36), Color(0.36, 0.34, 0.36))
	draw_rect(Rect2(-10, -36, 20, 36), line, false, 1.0)
	draw_circle(Vector2(0, -44), 11, Color(0.6, 0.6, 0.63))
	draw_circle(Vector2(0, -42), 7, Color(0.85, 0.7, 0.58))
	draw_circle(Vector2(9, -18), 4, Color(0.8, 0.62, 0.3))  # 리나의 주머니
