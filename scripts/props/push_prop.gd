@tool
class_name PushProp
extends Interactable
## 밀고 당기는 물건: 상자·통·수레·마차 (6장, player.json push, 임시 색 네모).
## 옆에서 G를 누른 채 이동하면 밀거나 당긴다. 4방향 한 칸(32px)씩, 무거울수록 느리다. G를 떼거나 맞으면 놓는다.
## 울타리 틈에 놓으면 바리케이드가 된다 (SiegeNight가 hp로 뚫림 막대를 센다).

const CELL := 32.0
## 종류마다 바닥 크기 (칸)
const CELLS := {"crate": Vector2i(1, 1), "barrel": Vector2i(1, 1), "cart": Vector2i(2, 1), "wagon": Vector2i(3, 1)}

@export_enum("crate", "barrel", "cart", "wagon") var prop: String = "crate":
	set(v): prop = v; queue_redraw()

## 뚫림: 0 → max_hold (quests.json siege.barricade.hp_by_kind). 다 차면 부서진다
var gnawed: float = 0.0
## 지금 달라붙은 망자 수 (그림용)
var gnawers: int = 0
var _holder: Player = null
var _look: Vector2i
var _step: Vector2i
var _t: float = 0.0
var _from: Vector2
var _body: StaticBody2D
var _box: RectangleShape2D


func _init() -> void:
	kind = "gear"
	label_key = "PROMPT_GRAB"
	prompt_offset = Vector2(0, -56)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	super._ready()
	add_to_group("push_prop")
	_body = StaticBody2D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	var cs := CollisionShape2D.new()
	_box = RectangleShape2D.new()
	_box.size = px_size() - Vector2(2, 4)
	cs.shape = _box
	_body.add_child(cs)
	add_child(_body)
	OverHead.attach(self, _draw_bar)


func px_size() -> Vector2:
	return Vector2(CELLS[prop]) * CELL


func max_hold() -> float:
	return float(GameData.quests_all.get("siege_buddlemok", {}).get("siege", {}).get("barricade", {}).get("hp_by_kind", {}).get(prop, 20))


## 차지한 네모 (맵 좌표)
func area() -> Rect2:
	return Rect2(global_position - px_size() / 2.0, px_size())


func get_range_px() -> float:
	return px_size().x / 2.0 + 34.0


func _on_interact(p: Player) -> void:
	if p.pose != "":
		return
	var d := global_position - p.global_position
	var half := px_size() / 2.0
	_look = Vector2i(int(signf(d.x)), 0) if absf(d.x) - half.x > absf(d.y) - half.y else Vector2i(0, int(signf(d.y)))
	_holder = p
	_step = Vector2i.ZERO
	p.pose = "push"
	p.aim_override = Vector2(_look)
	p.velocity = Vector2.ZERO
	enabled = false


func let_go() -> void:
	if _holder:
		if _holder.pose == "push":
			_holder.pose = ""
		_holder.aim_override = Vector2.ZERO
		_holder.queue_redraw()
	_holder = null
	enabled = true


## 그 자리에 다른 것이 없나 (1번 = 벽·물건)
func _free(at: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _box
	q.transform = Transform2D(0.0, at)
	q.collision_mask = 1
	q.exclude = [_body.get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _holder == null:
		return
	if _holder.health.is_down() or _holder.health.is_pushed() or _holder.pose != "push":
		let_go()
		return
	if _step != Vector2i.ZERO:
		var rule: Dictionary = GameData.player.get("push", {}).get("speed_mult", {})
		var mps := _holder.walk_speed / NoiseBus.METER * float(rule.get(prop, 0.7))
		var before := global_position
		_t += delta * mps * NoiseBus.METER / CELL
		global_position = _from + Vector2(_step) * CELL * minf(_t, 1.0)
		_holder.move_and_collide(global_position - before)
		if _t >= 1.0:
			_step = Vector2i.ZERO
		queue_redraw()
		return
	if not Input.is_action_pressed("interact"):
		let_go()
		return
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v.length() < 0.4:
		return
	var want := Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y)))
	if not _free(global_position + Vector2(want) * CELL):
		return
	# 당길 때는 테오 뒤도 비어 있어야 한다. 옆으로는 물건과 나란히 끈다
	if want != _look and _holder.test_move(_holder.global_transform, Vector2(want) * CELL):
		return
	_step = want
	_from = global_position
	_t = 0.0
	var noise: Dictionary = GameData.player.get("push", {}).get("noise_m", {})
	NoiseBus.make_noise(global_position, float(noise.get("night" if GameState.is_night else "day", 2.0)))


## 망자가 물어뜯는다. 다 뚫리면 부서지고 true
func gnaw(amount: float) -> bool:
	gnawed += amount
	queue_redraw()
	if gnawed < max_hold():
		return false
	HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))
	HitFeel.spawn_impact(get_parent(), global_position + Vector2(0, -16), "heavy", 3)
	if _holder:
		let_go()
	remove_from_group("push_prop")
	queue_free()
	return true


func _draw() -> void:
	var s := px_size()
	var wood := Color(0.6, 0.44, 0.26)
	var line := Color(0.18, 0.12, 0.08)
	var top := Rect2(-s.x / 2 + 1, -s.y / 2 - 22, s.x - 2, s.y + 20)
	match prop:
		"barrel":
			draw_rect(top.grow_individual(-3, 0, -3, 0), wood.darkened(0.12))
			for y: float in [-28.0, -8.0]:
				draw_rect(Rect2(-s.x / 2 + 3, y, s.x - 6, 4), Color(0.4, 0.4, 0.44))
		"crate":
			draw_rect(top, wood)
			draw_line(top.position, top.end, wood.darkened(0.35), 3.0)
		_:
			for x: float in [-s.x * 0.32, s.x * 0.32]:
				draw_circle(Vector2(x, 6), 13, line)
				draw_circle(Vector2(x, 6), 9, wood.darkened(0.3))
			draw_rect(top.grow_individual(0, 0, 0, -10), wood)
			for i in int(s.x / 16.0):
				draw_line(Vector2(top.position.x + 16 * i, top.position.y), Vector2(top.position.x + 16 * i, top.end.y - 10), wood.darkened(0.3), 2.0)
	if gnawed > 0.0:
		var k := gnawed / max_hold()
		for i in int(1 + k * 4):
			var c := Vector2(-s.x * 0.3 + i * s.x * 0.17, -26)
			draw_polyline(PackedVector2Array([c, c + Vector2(6, 10), c + Vector2(1, 18), c + Vector2(8, 30)]), line, 2.0)


## 뚫림 막대
func _draw_bar(c: CanvasItem) -> void:
	if gnawed <= 0.0:
		return
	c.draw_rect(Rect2(-32, -58, 64, 9), Color(0.1, 0.1, 0.14, 0.85))
	c.draw_rect(Rect2(-31, -57, 62 * clampf(gnawed / max_hold(), 0.0, 1.0), 7), Color(0.95, 0.35, 0.25) if gnawers > 0 else Color(0.75, 0.55, 0.3))
