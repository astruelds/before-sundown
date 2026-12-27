class_name SunLock
extends Node2D
## 문양 자물쇠 (docs/game_data.md 13-9, data/puzzles.json): 벽화의 단서대로 해 문양 바위를 바닥 홈에 놓으면 문이 열린다.
## 이 노드의 위치 = 5×5 문양 판의 왼쪽 위 모서리. 바위(PushStone)는 여기서 만들어 World(Y Sort)에 넣는다.
## 되돌리기: 바위를 잡은 채 2초 가만히 있거나, 퍼즐 방에서 멀리 나가면 처음 자리로. 세 번 되돌리면 테오가 혼잣말로 귀띔한다.

signal solved

const CELL := 32.0

@export var puzzle_id: String = "sun_lock_ch5"
@export var walls: TileMapLayer
@export var door: SunDoor
## 귀띔 대사 id
@export var hint_id: String = "bark_sun_lock_hint"

var data: Dictionary = {}
var stones: Array[PushStone] = []
var resets: int = 0
var _done: bool = false


func flag() -> String:
	return "puzzle_" + puzzle_id


func _ready() -> void:
	data = GameData.get_puzzle(puzzle_id)
	_done = GameState.flags.get(flag(), false)
	for s: Dictionary in data.get("stones", []):
		var st := PushStone.new()
		st.lock = self
		st.glyph = str(s["glyph"])
		st.start_cell = _cell_of(s["start"])
		st.slot = _cell_of(s["slot"])
		st.cell = st.slot if _done else st.start_cell
		st.sunk = 1.0 if _done else 0.0
		st.position = center_of(st.cell)
		stones.append(st)
		get_parent().get_node("World").add_child.call_deferred(st)
	if _done and door:
		door.open_now()


static func _cell_of(a: Array) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))


## 판의 칸 → 맵 좌표 (칸 가운데)
func center_of(c: Vector2i) -> Vector2:
	return global_position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(((p - global_position) / CELL).floor())


func room() -> Rect2i:
	var r: Array = data.get("room", [0, 0, 5, 5])
	return Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))


## 비어 있는 칸인가. 바위는 퍼즐 방 안에서만, 가라앉은 바위 위로는 못 간다 (사람은 밟고 지나간다)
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


## 바위가 한 칸을 다 움직였다: 제 홈이면 가라앉고, 남의 홈이면 들썩인다
func settled(s: PushStone) -> void:
	if s.cell == s.slot:
		s.sink()
		if stones.all(func(o: PushStone) -> bool: return o.cell == o.slot):
			_solve()
	elif stones.any(func(o: PushStone) -> bool: return o.slot == s.cell):
		s.refuse()


func _solve() -> void:
	_done = true
	GameState.flags[flag()] = true
	await get_tree().create_timer(0.9, false).timeout
	HitFeel.shake_camera(get_tree(), HitFeel.grade("crit"))
	if door:
		door.open()
	solved.emit()


func reset_all() -> void:
	if _done:
		return
	for s in stones:
		s.go_home()
	var p := get_tree().get_first_node_in_group("player") as Player
	for s in stones:  # 바위가 테오 위에 놓이면 방 문 쪽으로 비켜 세운다
		if p and p.global_position.distance_to(s.global_position) < CELL * 0.9:
			p.global_position = center_of(Vector2i(-2, 2))
	resets += 1
	if p and resets >= int(GameData.puzzle_rules().get("hint_after_resets", 3)):
		SpeechBubble.say(p, hint_id)


func _physics_process(_delta: float) -> void:
	if _done or stones.all(func(s: PushStone) -> bool: return s.cell == s.start_cell):
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and not room().grow(3).has_point(cell_at(p.global_position)):
		for s in stones:
			s.go_home()


# ---------------------------------------------------------------- 그림 (임시)

## 해 문양: rise = 땅에서 솟는 반쪽 해(노랑) / noon = 빛살이 긴 둥근 해(흰 금빛) / set = 땅 밑으로 잠기는 반쪽 해(붉음)
static func glyph_color(glyph: String) -> Color:
	match glyph:
		"rise": return Color(1.0, 0.78, 0.25)
		"noon": return Color(1.0, 0.95, 0.72)
	return Color(0.9, 0.38, 0.22)


static func draw_glyph(c: CanvasItem, at: Vector2, r: float, glyph: String, col: Color) -> void:
	var line := maxf(1.0, r * 0.18)
	if glyph == "noon":
		c.draw_circle(at, r * 0.5, col)
		for k in 8:
			var d := Vector2.from_angle(TAU * k / 8.0)
			c.draw_line(at + d * r * 0.65, at + d * r, col, line)
		return
	var up := -1.0 if glyph == "rise" else 1.0
	var half := PackedVector2Array()
	for k in 13:
		half.append(at + Vector2(cos(PI * k / 12.0), up * sin(PI * k / 12.0)) * r * 0.55)
	c.draw_colored_polygon(half, col)
	c.draw_line(at + Vector2(-r, 0), at + Vector2(r, 0), col, line)
	for a: float in [0.25, 0.5, 0.75]:
		var d := Vector2(cos(PI * a), up * sin(PI * a))
		c.draw_line(at + d * r * 0.7, at + d * r, col, line)


## 단서 그림: 5×5 칸과 세 해의 자리 (벽화와 읽을거리 창이 함께 쓴다). at = 왼쪽 위
static func draw_plan(c: CanvasItem, id: String, at: Vector2, cell: float, ink: Color, shade: float = 0.0) -> void:
	var d := GameData.get_puzzle(id)
	var g := _cell_of(d.get("grid", [5, 5]))
	for x in g.x + 1:
		c.draw_line(at + Vector2(x, 0) * cell, at + Vector2(x, g.y) * cell, ink, 1.0)
	for y in g.y + 1:
		c.draw_line(at + Vector2(0, y) * cell, at + Vector2(g.x, y) * cell, ink, 1.0)
	for s: Dictionary in d.get("stones", []):
		var p := at + (Vector2(_cell_of(s["slot"])) + Vector2(0.5, 0.5)) * cell
		c.draw_rect(Rect2(p - Vector2.ONE * cell / 2.0, Vector2.ONE * cell).grow(-1), Color(0.2, 0.14, 0.1))
		draw_glyph(c, p, cell * 0.45, str(s["glyph"]), glyph_color(str(s["glyph"])).darkened(shade))


func _draw() -> void:
	var g := _cell_of(data.get("grid", [5, 5]))
	draw_rect(Rect2(Vector2(-6, -6), Vector2(g) * CELL + Vector2(12, 12)), Color(0.34, 0.31, 0.29))
	for x in g.x:
		for y in g.y:
			var r := Rect2(Vector2(x, y) * CELL, Vector2(CELL, CELL)).grow(-2)
			draw_rect(r, Color(0.23, 0.21, 0.2))
			draw_rect(r, Color(0.14, 0.12, 0.12), false, 1.0)
	for s in stones:  # 가라앉은 바위는 바닥의 일부: 빛나는 해 문양으로 여기서 그린다 (사람 발밑)
		if s.sunk >= 1.0:
			var at := (Vector2(s.cell) + Vector2(0.5, 0.5)) * CELL
			var col := glyph_color(s.glyph)
			draw_rect(Rect2(at - Vector2(15, 15), Vector2(30, 30)), Color(0.58, 0.53, 0.47))
			draw_rect(Rect2(at - Vector2(15, 15), Vector2(30, 30)), Color(col, 0.8), false, 3.0)
			draw_glyph(self, at, 12.0, s.glyph, col)
