class_name SunLock
extends Node2D
## 해의 자물쇠 (docs/script_review.md 5장 "퍼즐", data/puzzles.json sun_lock_ch5): 창조에서 십자가까지.
## 3×3 판의 칸마다 빗금이 칸 번호만큼 새겨져 있다. 그림 돌(PushStone) 여덟 개를 벽화의 순서대로 놓는다.
##   맞는 칸 → 딸깍, 천장에서 빛줄기. 틀린 칸 → 툭 (벌 없음).
##   여덟 개가 다 놓이면 → 빛이 흐려지고 돌판에 금이 가며 9번 칸에 십자가 홈이 드러난다.
##   홈 앞에서 G → 목걸이를 올린다 → 빛이 돌아오고 금이 메워지며 문이 열린다. 목걸이는 다시 테오에게.
## 이 노드의 위치 = 판의 왼쪽 위 모서리. 돌은 여기서 만들어 World(Y Sort)에 넣는다.

signal solved

const CELL := 32.0

@export var puzzle_id: String = "sun_lock_ch5"
@export var walls: TileMapLayer
@export var door: SunDoor

var data: Dictionary = {}
var stones: Array[PushStone] = []
var _done: bool = false
var _slot_spot: Interactable        # 9번 칸의 십자가 홈
var _torch_k: float = 1.0           # 지금 횃불 세기
var _sky: Skylight                  # 천장 틈의 빛. 돌이 제자리에 놓일수록 방이 밝아진다
var _light: Node2D                  # 빛줄기 (사람보다 위에)
var _dim: float = 0.0               # 빛이 흐려진 정도
var _crack: float = 0.0             # 돌판의 금
var _groove: float = 0.0            # 십자가 홈이 드러난 정도
var _gold: float = 0.0              # 홈에 놓인 목걸이의 금빛
var _turn: float = 0.0              # 자물쇠 고리가 돈 각도
var _stuck_s: float = 0.0           # 빛줄기가 늘지 않은 시간
var _told: int = 0                  # 몇 번째 귀띔까지 했나
var glow: float = 0.0               # 다음 돌과 놓을 칸이 희미하게 빛난다 (마지막 귀띔)


func flag() -> String:
	return "puzzle_" + puzzle_id


func _ready() -> void:
	data = GameData.get_puzzle(puzzle_id)
	_done = GameState.flags.get(flag(), false)
	var world := get_parent().get_node("World")
	for s: Dictionary in data.get("stones", []):
		var st := PushStone.new()
		st.lock = self
		st.number = int(s["n"])
		st.start_cell = _cell_of(s["start"])
		st.slot = slot_of(st.number)
		st.cell = st.slot if _done else st.start_cell
		st.sunk = 1.0 if _done else 0.0
		st.beam = st.sunk
		st.position = center_of(st.cell)
		stones.append(st)
		world.add_child.call_deferred(st)
	_slot_spot = _spot(center_of(slot_of(9)), "PROMPT_PLACE_CROSS")
	_slot_spot.enabled = false
	_slot_spot.interacted.connect(_place_cross)
	var lever := _spot(center_of(_cell_of(data.get("lever", [-4, 4]))), "PROMPT_LEVER_RESET")
	lever.enabled = not _done
	lever.interacted.connect(func(_p: Player): reset_all())
	lever.draw.connect(_draw_lever.bind(lever))
	solved.connect(func(): lever.enabled = false)
	_sky = Skylight.new()
	_sky.always = true
	_sky.radius_m = 0.0
	_sky.position = Vector2(1.5, 1.5) * CELL
	add_child(_sky)
	_light = Node2D.new()
	_light.z_index = 900
	_light.z_as_relative = false
	_light.draw.connect(_draw_light)
	add_child(_light)
	if _done:
		_groove = 1.0
		_turn = PI
		if door:
			door.open_now()


func _spot(at: Vector2, label: String) -> Interactable:
	var i := Interactable.new()
	i.kind = "gear"
	i.label_key = label
	i.prompt_offset = Vector2(0, -46)
	i.position = at
	get_parent().get_node("World").add_child.call_deferred(i)
	return i


static func _cell_of(a: Array) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))


## 칸 번호(1~9) → 판의 칸
static func slot_of(n: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i((n - 1) % 3, (n - 1) / 3)


## 판의 칸 → 맵 좌표 (칸 가운데)
func center_of(c: Vector2i) -> Vector2:
	return global_position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(((p - global_position) / CELL).floor())


func room() -> Rect2i:
	var r: Array = data.get("room", [0, 0, 5, 5])
	return Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))


## 비어 있는 칸인가. 돌은 퍼즐 방 안에서만, 가라앉은 돌 위로는 못 간다 (사람은 밟고 지나간다)
func is_free(c: Vector2i, for_stone: PushStone = null) -> bool:
	if walls and walls.get_cell_source_id(walls.local_to_map(walls.to_local(center_of(c)))) != -1:
		return false
	if for_stone and not room().has_point(c):
		return false
	for s in stones:
		if s != for_stone and s.cell == c and (for_stone or s.sunk < 1.0):
			return false
	for n in get_tree().get_nodes_in_group("targetable"):
		if n is Node2D and (n as Node2D).global_position.distance_to(center_of(c)) < CELL * 0.8:
			return false
	return true


func placed() -> int:
	return stones.filter(func(s: PushStone) -> bool: return s.cell == s.slot).size()


## 돌이 한 칸을 다 움직였다: 제 칸이면 딸깍 가라앉고, 판의 다른 칸이면 툭 소리만
func settled(s: PushStone) -> void:
	if s.cell == s.slot:
		s.sink()
		SfxCue.play(get_parent(), s.global_position, "stone_click")
		_stuck_s = 0.0
		_told = 0
		glow = 0.0
		create_tween().tween_method(func(v: float): s.beam = v, 0.0, 1.0, 0.6)
		if placed() == stones.size():
			_break_order()
	elif Rect2i(0, 0, 3, 3).has_point(s.cell):
		SfxCue.play(get_parent(), s.global_position, "stone_thud")
		s.refuse()


## 여덟째까지 놓였다: 빛이 흐려지고, 금이 번지고, 9번 칸이 가라앉으며 십자가 홈이 드러난다
func _break_order() -> void:
	await get_tree().create_timer(1.0, false).timeout
	HitFeel.shake_camera(get_tree(), HitFeel.grade("heavy"))
	SfxCue.play(get_parent(), center_of(Vector2i(1, 1)), "stone_crack")
	var t := create_tween().set_parallel()
	t.tween_property(self, "_dim", 1.0, 1.6)
	t.tween_property(self, "_crack", 1.0, 1.4)
	t.tween_property(self, "_groove", 1.0, 1.0).set_delay(1.5)
	await t.finished
	_slot_spot.enabled = true


## 테오가 목걸이를 홈에 올린다
func _place_cross(player: Player) -> void:
	_slot_spot.enabled = false
	_done = true
	GameState.flags[flag()] = true
	player.pose = "climb"
	player.velocity = Vector2.ZERO
	SfxCue.play(get_parent(), center_of(slot_of(9)), "relic_glow")
	await create_tween().tween_property(self, "_gold", 1.0, 0.9).finished
	var t := create_tween().set_parallel()
	t.tween_property(self, "_dim", 0.0, 1.2)
	t.tween_property(self, "_crack", 0.0, 1.2)
	t.tween_property(self, "_turn", PI, 1.8).set_trans(Tween.TRANS_CUBIC)
	await t.finished
	HitFeel.shake_camera(get_tree(), HitFeel.grade("crit"))
	if door:
		door.open()
	await get_tree().create_timer(1.0, false).timeout
	create_tween().tween_property(self, "_gold", 0.0, 0.6)  # 목걸이는 다시 테오의 손으로
	player.pose = ""
	player.queue_redraw()
	solved.emit()


## 입구 옆 돌손잡이: 돌이 모두 처음 자리로
func reset_all() -> void:
	if _done or _groove > 0.0:
		return
	SfxCue.play(get_parent(), global_position, "stone_thud")
	for s in stones:
		s.go_home()
	var p := get_tree().get_first_node_in_group("player") as Player
	for s in stones:  # 돌이 테오 위에 놓이면 손잡이 옆으로 비켜 세운다
		if p and p.global_position.distance_to(s.global_position) < CELL * 0.9:
			p.global_position = center_of(_cell_of(data.get("lever", [-4, 4]))) + Vector2(0, -20)


# ---------------------------------------------------------------- 귀띔

func _physics_process(delta: float) -> void:
	queue_redraw()
	_light.queue_redraw()
	var bright: Dictionary = data.get("light_m", {})
	var beams := 0.0
	for s in stones:
		beams += s.beam if s.number != 8 else 0.0
	var weak := 1.0 - float(bright.get("dim", 0.45)) * _dim
	_sky.radius_m = (float(bright.get("base", 1.0)) + float(bright.get("per_beam", 0.5)) * beams) * weak if beams > 0.0 else 0.0
	if not is_equal_approx(weak, _torch_k):  # 여덟째 돌 → 관의 횃불도 약해지고, 목걸이를 올리면 다시 밝아진다
		_torch_k = weak
		get_tree().set_group("oil_torch", "strength", weak)
	if _done:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.pose == "climb" or not room().has_point(cell_at(p.global_position)):
		return
	var hint: Dictionary = data.get("hints", {})
	_stuck_s += delta
	if _slot_spot.enabled:  # 여덟을 다 놓았다
		if _told == 0 and _stuck_s >= float(hint.get("cross_s", 30)):
			_told = 1
			SpeechBubble.say(p, "bark_sun_lock_cross")
		elif _told == 1 and _stuck_s >= float(hint.get("cross_s", 30)) + float(hint.get("cross_glow_s", 30)):
			_told = 2
			_cross_glow(p)
	elif _told == 0 and _stuck_s >= float(hint.get("stuck_s", 120)):
		_told = 1
		SpeechBubble.say(p, "bark_sun_lock_hint")
	elif _told == 1 and _stuck_s >= float(hint.get("stuck_s", 120)) + float(hint.get("glow_s", 60)):
		_told = 2
	if _told == 2 and not _slot_spot.enabled:
		glow = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 350.0)


## 다음에 옮길 돌 (귀띔): 번호가 가장 작은, 아직 안 놓인 돌. 가운데 칸(5번)은 둘레가 막히기 전에 먼저
func next_stone() -> PushStone:
	var left := stones.filter(func(s: PushStone) -> bool: return s.cell != s.slot)
	if left.is_empty():
		return null
	var open := [2, 4, 6, 8].filter(func(n: int) -> bool: return left.any(func(s: PushStone) -> bool: return s.number == n))
	for s: PushStone in left:
		if s.number == 5 and open.size() <= 1:
			return s
	return left[0]


## 테오의 목걸이가 희미하게 빛난다
func _cross_glow(p: Player) -> void:
	var n := Node2D.new()
	n.position = Vector2(0, -34)
	n.z_index = 5
	n.draw.connect(func():
		n.draw_circle(Vector2.ZERO, 16, Color(1, 0.85, 0.4, 0.25))
		n.draw_circle(Vector2.ZERO, 8, Color(1, 0.9, 0.6, 0.5)))
	p.add_child(n)
	var t := n.create_tween().set_loops()
	t.tween_property(n, "modulate:a", 0.2, 0.7)
	t.tween_property(n, "modulate:a", 1.0, 0.7)
	solved.connect(n.queue_free)


# ---------------------------------------------------------------- 그림 (임시)

## 칸 번호만큼의 빗금. 다섯은 넷에 가로질러 하나를 그은 묶음 (docs/art/puzzle/tally_tiles.png)
static func draw_tally(c: CanvasItem, at: Vector2, n: int, r: float, col: Color) -> void:
	var gap := r * 0.26
	var bars := (4 if n >= 5 else n) + maxi(0, n - 5)
	var wide := gap * (bars - 1) + (gap * 0.6 if n > 5 else 0.0)
	var x := -wide / 2.0
	for i in bars:
		if n > 5 and i == 4:
			x += gap * 0.6
		c.draw_line(at + Vector2(x - r * 0.04, -r * 0.5), at + Vector2(x + r * 0.04, r * 0.5), col, maxf(1.5, r * 0.1))
		if n >= 5 and i == 3:
			c.draw_line(at + Vector2(-wide / 2.0 - gap * 0.5, r * 0.35), at + Vector2(x + gap * 0.5, -r * 0.3), col, maxf(1.5, r * 0.1))
		x += gap


## 그림 돌에 새긴 그림 (puzzles.json stones). r = 그림의 반지름
static func draw_picture(c: CanvasItem, at: Vector2, r: float, n: int) -> void:
	var u := r / 12.0
	var w := maxf(1.0, 1.6 * u)
	match n:
		1:  # 어둠을 가르는 빛줄기
			c.draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2), Color(0.07, 0.07, 0.1))
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-2, -12) * u, at + Vector2(3, -12) * u, at + Vector2(10, 12) * u, at + Vector2(-8, 12) * u]), Color(1.0, 0.95, 0.7))
		2:  # 구름과 물결
			for p: Vector3 in [Vector3(-5, -4, 4), Vector3(0, -6, 5), Vector3(5, -4, 4)]:
				c.draw_circle(at + Vector2(p.x, p.y) * u, p.z * u, Color(0.92, 0.95, 1.0))
			for y: float in [5.0, 9.0]:
				c.draw_polyline(PackedVector2Array([at + Vector2(-11, y) * u, at + Vector2(-6, y - 3) * u, at + Vector2(-1, y) * u, at + Vector2(4, y - 3) * u, at + Vector2(10, y) * u]), Color(0.4, 0.68, 0.92), w)
		3:  # 언덕과 열매 맺는 나무
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-12, 11) * u, at + Vector2(-6, 4) * u, at + Vector2(3, 3) * u, at + Vector2(12, 8) * u, at + Vector2(12, 11) * u]), Color(0.42, 0.66, 0.3))
			c.draw_line(at + Vector2(2, 4) * u, at + Vector2(2, -4) * u, Color(0.62, 0.42, 0.24), 2.0 * u)
			c.draw_circle(at + Vector2(2, -6) * u, 5.5 * u, Color(0.34, 0.62, 0.28))
			for p: Vector2 in [Vector2(0, -8), Vector2(5, -5), Vector2(1, -3)]:
				c.draw_circle(at + p * u, 1.4 * u, Color(0.92, 0.3, 0.24))
			c.draw_line(at + Vector2(-7, 4) * u, at + Vector2(-7, -1) * u, Color(0.5, 0.78, 0.36), w)
			c.draw_line(at + Vector2(-7, 0) * u, at + Vector2(-10, -3) * u, Color(0.5, 0.78, 0.36), w)
		4:  # 해·초승달·별
			c.draw_circle(at + Vector2(-5, -4) * u, 4.5 * u, Color(1.0, 0.82, 0.3))
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0)
				c.draw_line(at + Vector2(-5, -4) * u + d * 5.5 * u, at + Vector2(-5, -4) * u + d * 7.5 * u, Color(1.0, 0.82, 0.3), w)
			c.draw_arc(at + Vector2(6, 4) * u, 4.5 * u, PI * 0.35, PI * 1.65, 12, Color(0.86, 0.9, 1.0), 2.6 * u)
			for p: Vector2 in [Vector2(7, -8), Vector2(-6, 8), Vector2(1, 9)]:
				c.draw_circle(at + p * u, 1.3 * u, Color(1, 1, 0.9))
		5:  # 새와 물고기
			c.draw_polyline(PackedVector2Array([at + Vector2(-10, -8) * u, at + Vector2(-4, -4) * u, at + Vector2(0, -7) * u, at + Vector2(4, -4) * u, at + Vector2(10, -8) * u]), Color(0.95, 0.95, 0.98), 2.2 * u)
			c.draw_set_transform(at + Vector2(-1, 6) * u, 0.0, Vector2(1.0, 0.55))
			c.draw_circle(Vector2.ZERO, 7 * u, Color(0.36, 0.72, 0.82))
			c.draw_set_transform(Vector2.ZERO)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(5, 6) * u, at + Vector2(11, 2) * u, at + Vector2(11, 10) * u]), Color(0.36, 0.72, 0.82))
			c.draw_circle(at + Vector2(-5, 5) * u, 1.0 * u, Color(0.05, 0.1, 0.14))
		6:  # 짐승과 손잡은 두 사람
			for x: float in [-3.5, 3.5]:
				var p := at + Vector2(x, -6) * u
				c.draw_circle(p + Vector2(0, -3) * u, 2.2 * u, Color(0.95, 0.8, 0.64))
				c.draw_line(p, p + Vector2(0, 6) * u, Color(0.95, 0.8, 0.64), 2.4 * u)
			c.draw_line(at + Vector2(-3.5, -4) * u, at + Vector2(3.5, -4) * u, Color(0.95, 0.8, 0.64), w)
			c.draw_circle(at + Vector2(-9, 5) * u, 3.4 * u, Color(0.72, 0.42, 0.18))   # 사자
			c.draw_circle(at + Vector2(-9, 5) * u, 2.0 * u, Color(0.92, 0.72, 0.38))
			c.draw_rect(Rect2(at + Vector2(-7, 4) * u, Vector2(7, 4) * u), Color(0.92, 0.72, 0.38))
			c.draw_rect(Rect2(at + Vector2(3, 4) * u, Vector2(6, 4) * u), Color(0.94, 0.94, 0.9))  # 양
			c.draw_circle(at + Vector2(10, 4) * u, 2.0 * u, Color(0.94, 0.94, 0.9))
			for x: float in [-6.0, -1.5, 4.0, 8.0]:
				c.draw_line(at + Vector2(x, 8) * u, at + Vector2(x, 11) * u, Color(0.8, 0.7, 0.5), w)
		7:  # 동산과 무지개
			var bow := [Color(0.9, 0.36, 0.32), Color(0.95, 0.8, 0.34), Color(0.4, 0.75, 0.45), Color(0.4, 0.6, 0.92)]
			for i in 4:
				c.draw_arc(at + Vector2(0, 5) * u, (11.0 - i * 2.0) * u, PI, TAU, 18, bow[i], 2.0 * u)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-12, 11) * u, at + Vector2(-5, 5) * u, at + Vector2(5, 5) * u, at + Vector2(12, 11) * u]), Color(0.44, 0.7, 0.36))
		8:  # 금 간 돌과 가시덤불
			c.draw_circle(at + Vector2(0, -2) * u, 7.5 * u, Color(0.56, 0.54, 0.52))
			c.draw_polyline(PackedVector2Array([at + Vector2(-1, -10) * u, at + Vector2(2, -5) * u, at + Vector2(-2, -1) * u, at + Vector2(1, 6) * u]), Color(0.06, 0.05, 0.06), 2.2 * u)
			c.draw_polyline(PackedVector2Array([at + Vector2(-12, 9) * u, at + Vector2(-6, 5) * u, at + Vector2(0, 10) * u, at + Vector2(6, 5) * u, at + Vector2(12, 9) * u]), Color(0.42, 0.24, 0.18), 1.8 * u)
			for p: Vector2 in [Vector2(-9, 7), Vector2(-3, 8), Vector2(3, 7), Vector2(9, 7)]:
				c.draw_line(at + p * u, at + (p + Vector2(1, -4)) * u, Color(0.42, 0.24, 0.18), w)


## 벽화 (읽을거리 창): 3×3 칸에 제목과 짧은 글귀만, 그림은 없다
static func draw_mural(c: Control, id: String, box: Vector2, ink: Color) -> void:
	var en := TranslationServer.get_locale().begins_with("en")
	var cell := box / 3.0
	var font := c.get_theme_default_font()
	for e: Dictionary in GameData.get_puzzle(id).get("mural", []):
		var r := Rect2(Vector2(slot_of(int(e["n"]))) * cell, cell).grow(-5)
		c.draw_rect(r, Color(0.45, 0.34, 0.2, 0.16))
		c.draw_rect(r, ink, false, 2.0)
		var title := str(e["title_en" if en else "title_ko"])
		var verse := str(e["verse_en" if en else "verse_ko"])
		c.draw_multiline_string(font, r.position + Vector2(8, 40), title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16, 32, 2, ink)
		c.draw_multiline_string(font, r.position + Vector2(8, 105), verse, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16, 25, 3, ink.lightened(0.15))


func _draw() -> void:
	var mid := Vector2(1.5, 1.5) * CELL
	# 자물쇠 고리: 판 둘레의 해 고리. 풀리면 반 바퀴 돈다
	draw_arc(mid, 76, 0, TAU, 48, Color(0.32, 0.27, 0.22), 7.0)
	for k in 12:
		var d := Vector2.from_angle(TAU * k / 12.0 + _turn)
		draw_line(mid + d * 72, mid + d * 82, Color(0.8, 0.62, 0.3).darkened(0.35 - 0.35 * _gold), 3.0)
	draw_rect(Rect2(Vector2(-6, -6), Vector2(3, 3) * CELL + Vector2(12, 12)), Color(0.2, 0.18, 0.17))
	for n in range(1, 10):
		var c := slot_of(n)
		var at := (Vector2(c) + Vector2(0.5, 0.5)) * CELL
		var r := Rect2(Vector2(c) * CELL, Vector2(CELL, CELL)).grow(-1)
		var s := _sunk_at(n)
		if s:
			draw_rect(r, Color(0.3, 0.3, 0.32))
			draw_picture(self, at, 12.0, n)
			draw_rect(r, Color(1.0, 0.86, 0.5, 0.9 * (1.0 - 0.75 * _dim)), false, 2.0)
			continue
		var deep := _groove if n == 9 else 0.0
		draw_rect(r, Color(0.46, 0.43, 0.4).darkened(0.3 * deep))
		draw_rect(r, Color(0.14, 0.12, 0.12), false, 1.0)
		if n != 9 or deep < 1.0:
			draw_tally(self, at, n, 13.0, Color(0.1, 0.08, 0.08, 1.0 - deep))
		if n == 9 and deep > 0.0:
			var groove := Color(0.05, 0.04, 0.05, deep)
			draw_line(at + Vector2(0, -12), at + Vector2(0, 12), groove, 6.0)
			draw_line(at + Vector2(-8, -4), at + Vector2(8, -4), groove, 6.0)
			if _gold > 0.0:
				draw_circle(at, 26.0, Color(1.0, 0.84, 0.4, 0.3 * _gold))
				draw_line(at + Vector2(0, -11), at + Vector2(0, 11), Color(1.0, 0.92, 0.6, _gold), 4.0)
				draw_line(at + Vector2(-7, -4), at + Vector2(7, -4), Color(1.0, 0.92, 0.6, _gold), 4.0)
	if glow > 0.0:
		var s := next_stone()
		if s:
			draw_rect(Rect2(Vector2(s.slot) * CELL, Vector2(CELL, CELL)), Color(1.0, 0.9, 0.55, 0.5 * glow), false, 4.0)
	if _crack > 0.0:  # 돌판 사이로 번지는 금
		for path: Array in [[Vector2(48, 80), Vector2(40, 60), Vector2(54, 44), Vector2(44, 20), Vector2(52, -4)], [Vector2(48, 80), Vector2(26, 72), Vector2(14, 84), Vector2(-4, 74)], [Vector2(48, 80), Vector2(66, 66), Vector2(84, 72), Vector2(100, 58)], [Vector2(54, 44), Vector2(76, 34), Vector2(98, 38)], [Vector2(40, 60), Vector2(18, 44), Vector2(-2, 46)]]:
			var pts := PackedVector2Array()
			for i in path.size():
				if float(i) / (path.size() - 1) <= _crack:
					pts.append(path[i])
			if pts.size() > 1:
				draw_polyline(pts, Color(0.03, 0.02, 0.03), 3.0)


func _sunk_at(n: int) -> PushStone:
	for s in stones:
		if s.number == n and s.sunk >= 1.0:
			return s
	return null


## 천장 틈에서 내려오는 빛줄기 (8번 '죄와 단절'에는 없다)
func _draw_light() -> void:
	for s in stones:
		if s.number == 8 or s.beam <= 0.0:
			continue
		var at := (Vector2(s.slot) + Vector2(0.5, 0.5)) * CELL
		var a := s.beam * (0.3 - 0.25 * _dim)
		var tall := 230.0 * s.beam
		_light.draw_polygon(PackedVector2Array([at + Vector2(-6, 12 - tall), at + Vector2(6, 12 - tall), at + Vector2(15, 12), at + Vector2(-15, 12)]),
			PackedColorArray([Color(1, 0.95, 0.75, 0.0), Color(1, 0.95, 0.75, 0.0), Color(1, 0.95, 0.75, a), Color(1, 0.95, 0.75, a)]))


func _draw_lever(l: Interactable) -> void:
	l.draw_rect(Rect2(-12, -12, 24, 14), Color(0.42, 0.38, 0.35))
	l.draw_rect(Rect2(-12, -12, 24, 14), Color(0.13, 0.11, 0.1), false, 2.0)
	l.draw_line(Vector2(0, -8), Vector2(9, -32), Color(0.6, 0.56, 0.5), 5.0)
	l.draw_circle(Vector2(9, -33), 5.0, Color(0.72, 0.67, 0.6))
