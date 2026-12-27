class_name PushStone
extends Interactable
## 밀고 당기는 바위 (docs/game_data.md 13-9). 옆에서 G를 누르고 있는 동안 잡는다.
## 바위 쪽으로 이동 = 밀기, 반대쪽 = 당기기, 4방향 한 칸(32px)씩. G를 떼거나 맞으면 놓는다.
## 잡은 채 2초 가만히 있으면 되돌리기. 어디로 갈 수 있는지·맞는 자리인지는 SunLock이 안다.

var lock: SunLock
var glyph: String = "noon"
var cell: Vector2i
var start_cell: Vector2i
var slot: Vector2i
var sunk: float = 0.0          # 0 = 바닥 위, 1 = 홈에 가라앉음
var _holder: Player = null
var _look: Vector2i            # 테오 → 바위 방향
var _step: Vector2i            # 지금 움직이는 방향 (0 = 멈춤)
var _t: float = 0.0
var _still: float = 0.0        # 잡은 채 가만히 있은 시간
var _body: StaticBody2D
var _dip: float = 0.0          # 틀린 홈에서 들썩이는 정도


func _init() -> void:
	kind = "gear"
	label_key = "PROMPT_GRAB"
	prompt_offset = Vector2(0, -52)


func _ready() -> void:
	super._ready()
	OverHead.attach(self, _draw_bar)
	_body = StaticBody2D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30, 28)
	cs.shape = rect
	_body.add_child(cs)
	add_child(_body)
	_refresh()


func _refresh() -> void:
	enabled = sunk <= 0.0 and _holder == null
	_body.collision_layer = 1 if sunk <= 0.0 else 0
	visible = sunk < 1.0  # 다 가라앉으면 SunLock이 바닥에 그린다
	lock.queue_redraw()
	queue_redraw()


func _on_interact(p: Player) -> void:
	if p.pose != "":
		return
	var d := global_position - p.global_position
	_look = Vector2i(int(signf(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, int(signf(d.y)))
	if not lock.is_free(cell - _look):
		return
	_holder = p
	_still = 0.0
	_step = Vector2i.ZERO
	p.pose = "push"
	p.aim_override = Vector2(_look)
	p.velocity = Vector2.ZERO
	p.create_tween().tween_property(p, "global_position", _side_spot(), 0.1)
	_refresh()


## 테오가 서는 자리: 바위 옆 칸
func _side_spot() -> Vector2:
	return global_position - Vector2(_look) * SunLock.CELL + Vector2(0, 4)


func let_go() -> void:
	if _holder:
		if _holder.pose == "push":
			_holder.pose = ""
		_holder.aim_override = Vector2.ZERO
		_holder.queue_redraw()
	_holder = null
	_refresh()


func _physics_process(delta: float) -> void:
	if _holder and (_holder.health.is_down() or _holder.health.is_pushed() or _holder.pose != "push"):
		let_go()  # 맞거나 쓰러졌다
	if _step != Vector2i.ZERO:
		_move(delta)
		return
	if _holder == null:
		return
	if not Input.is_action_pressed("interact"):
		let_go()
		return
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var want := Vector2i.ZERO
	if v.length() > 0.4:
		want = Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y)))
	if want == _look and lock.is_free(cell + want, self):
		_begin(want)
	elif want == -_look and lock.is_free(cell + want, self) and lock.is_free(cell + want * 2):
		_begin(want)
	elif want == Vector2i.ZERO:
		_still += delta
		queue_redraw()
		if _still >= float(GameData.puzzle_rules().get("reset_hold_s", 2.0)):
			lock.reset_all()
	else:
		_still = 0.0


func _begin(dir: Vector2i) -> void:
	_step = dir
	_t = 0.0
	_still = 0.0
	var noise: Dictionary = GameData.player.get("push", {}).get("noise_m", {})
	NoiseBus.make_noise(global_position, float(noise.get("night" if GameState.is_night else "day", 2.0)))


func _move(delta: float) -> void:
	_t += delta / float(GameData.puzzle_rules().get("step_s", {}).get(str(lock.data.get("weight", "heavy")), 1.2))
	global_position = lock.center_of(cell) + Vector2(_step) * SunLock.CELL * minf(_t, 1.0)
	if _holder:
		_holder.global_position = _side_spot()
	queue_redraw()
	if _t >= 1.0:
		cell += _step
		_step = Vector2i.ZERO
		global_position = lock.center_of(cell)
		lock.settled(self)


func sink() -> void:
	let_go()
	HitFeel.shake_camera(get_tree(), HitFeel.grade("normal"), 0.5)
	sunk = 0.01
	_refresh()
	var t := create_tween()
	t.tween_method(func(v: float):
		sunk = v
		queue_redraw(), 0.01, 1.0, 0.35)
	t.finished.connect(_refresh)


## 다른 해의 홈: 살짝 내려갔다 다시 올라온다
func refuse() -> void:
	var t := create_tween()
	t.tween_method(func(v: float):
		_dip = v
		queue_redraw(), 0.0, 1.0, 0.15)
	t.tween_method(func(v: float):
		_dip = v
		queue_redraw(), 1.0, 0.0, 0.25)


func go_home() -> void:
	let_go()
	_step = Vector2i.ZERO
	cell = start_cell
	sunk = 0.0
	global_position = lock.center_of(cell)
	_refresh()


func _draw() -> void:
	var high := 22.0 * (1.0 - sunk) - 7.0 * _dip
	var stone := Color(0.52, 0.47, 0.42)
	var dark := Color(0.13, 0.11, 0.1)
	var top := Rect2(-15, -15 - high, 30, 28)
	if high > 0.5:
		draw_rect(Rect2(-15, 13 - high, 30, high), stone.darkened(0.35))
	draw_rect(top, stone.lightened(0.12 * sunk))
	draw_rect(Rect2(-15, -15 - high, 30, 28 + high), dark, false, 2.0)
	var col := SunLock.glyph_color(glyph)
	if sunk > 0.0:
		draw_rect(top.grow(3), Color(col, 0.35 * sunk), false, 4.0)  # 맞았다: 빛난다
	SunLock.draw_glyph(self, top.get_center(), 12.0, glyph, col if sunk > 0.0 or _holder else col.darkened(0.25))
	if _step != Vector2i.ZERO:  # 끌리는 먼지
		for i in 3:
			draw_circle(-Vector2(_step) * (16.0 + i * 5.0) + Vector2(0, 10 - i * 4), 4.0 - i, Color(0.7, 0.64, 0.55, 0.45))


func _draw_bar(c: CanvasItem) -> void:
	if _holder == null or _still < 0.5:
		return
	var k := (_still - 0.5) / maxf(0.1, float(GameData.puzzle_rules().get("reset_hold_s", 2.0)) - 0.5)
	c.draw_rect(Rect2(-30, -62, 60, 7), Color(0.1, 0.1, 0.14, 0.85))
	c.draw_rect(Rect2(-29, -61, 58 * clampf(k, 0.0, 1.0), 5), Color(0.95, 0.8, 0.4))
	var font := ThemeDB.fallback_font
	var text := tr("PROMPT_PUZZLE_RESET")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	c.draw_string_outline(font, Vector2(-w / 2, -68), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0, 0, 0, 0.85))
	c.draw_string(font, Vector2(-w / 2, -68), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
