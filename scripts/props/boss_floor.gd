@tool
class_name BossFloor
extends Node2D
## 보스 방 바닥 (임시 그림): 문양이 새겨진 돌판 여섯, 공격 길 예고, 버려진 방패.
## 문양: 차례로 빛나며 순서를 보여 준다 → 잠깐 꺼진다 → 같은 순서로 청동 창살이 솟았다 들어간다 (그 위에 서 있으면 다침).
## 싸우는 동안 바닥 빛이 방을 밝힌다 (밤 시야의 "light_lure" 그룹, 낮·밤 상관없이). 망자는 부르지 않는다.

enum G { IDLE, SHOW, WAIT, BURST }

@export var room: Rect2 = Rect2():
	set(v): room = v; queue_redraw()
@export var cols: int = 3
@export var rows: int = 2

var glyph: G = G.IDLE
var order: Array[int] = []
var step: int = 0
## 싸우는 중이라 방이 밝다
var lit: bool = false:
	set(v): lit = v; queue_redraw()

var _t: float = 0.0
var _rule: Dictionary = {}
var _damage: float = 0.0
var _from: HitBody
var _burst_hit: bool = false
var _lane: Array = []            # [시작, 방향, 길이, 반폭, 굳었나]
var _shields: Array[Vector2] = []


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("light_lure")
		position = room.get_center()  # 밤 시야는 이 노드가 있는 자리 둘레를 밝힌다 (그림은 맵 좌표로 그린다)


# ---- 밤 시야가 묻는 것 (Skylight와 같은 함수들)
func is_lit() -> bool:
	return lit

func lure_kind() -> String:
	return "skylight"

func vision_radius_px() -> float:
	return float(GameData.undead_all.get("bosses", {}).get("boss_bronze_warrior", {}).get("pattern", {}).get("moves", {}).get("light_m", 11)) * NoiseBus.METER

func beast_keep_px() -> float:
	return 0.0

func lure_point() -> Vector2:
	return room.get_center()

func lure_pace_m() -> float:
	return 5.0


# ---- 문양
func is_busy() -> bool:
	return glyph != G.IDLE


func slab(i: int) -> Rect2:
	var s := room.size / Vector2(cols, rows)
	return Rect2(room.position + Vector2(i % cols, i / cols) * s, s)


func start(count: int, rule: Dictionary, damage: float, from: HitBody) -> void:
	order.clear()
	for i in cols * rows:
		order.append(i)
	order.shuffle()
	order.resize(mini(count, cols * rows))
	_rule = rule
	_damage = damage
	_from = from
	_go(G.SHOW, 0)
	SfxCue.play(self, room.get_center(), "boss_bronze_glyphs")  # 바닥 아래 장치가 덜컥
	HitFeel.shake_camera(get_tree(), HitFeel.grade("normal"), 0.7)


## 돌기둥에 박혔다: 방이 흔들리고, 둘레 천장에서 작은 돌이 떨어진다 (그림자 먼저). 서로 겹치지 않게 고른다
func drop_stones(around: Vector2, rule: Dictionary, damage: float, from: HitBody, parent: Node2D) -> void:
	SfxCue.play(self, around, "boss_bronze_pillar")
	HitFeel.shake_camera(get_tree(), HitFeel.grade("crit"), 1.5)
	var span: Array = rule.get("count", [2, 3])
	var spots: Array[Vector2] = []
	var want := randi_range(int(span[0]), int(span[1]))
	for tries in 200:
		if spots.size() >= want:
			break
		var at := around + Vector2.from_angle(randf() * TAU) * randf_range(float(rule.get("near_m", 1.2)), float(rule.get("far_m", 3.5))) * NoiseBus.METER
		if room.grow(-20.0).has_point(at) and spots.all(func(s: Vector2): return s.distance_to(at) > 44.0):
			spots.append(at)
	for i in spots.size():
		var st := FallingStone.new()
		st.warn_s = float(rule.get("warn_s", 1.0)) + float(rule.get("gap_s", 0.2)) * i
		st.fall_s = float(rule.get("fall_s", 0.25))
		st.radius_px = float(rule.get("radius_m", 0.55)) * NoiseBus.METER
		st.damage = damage
		st.from = from
		parent.add_child(st)
		st.global_position = spots[i]


func stop() -> void:
	glyph = G.IDLE
	order.clear()
	_shields.clear()
	get_tree().call_group("falling_stone", "queue_free")
	clear_lane()


func _go(g: G, i: int) -> void:
	glyph = g
	step = i
	_t = 0.0
	_burst_hit = false
	if g == G.BURST:
		HitFeel.shake_camera(get_tree(), HitFeel.grade("normal"), 0.7)
	queue_redraw()


## 지금 이 돌판에서 창살이 솟아 있나 (이 동안 밟고 있으면 다침)
func spiked(i: int) -> bool:
	return glyph == G.BURST and order[step] == i and _t <= float(_rule.get("burst_s", 0.35))


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or glyph == G.IDLE:
		return
	_t += delta
	queue_redraw()
	match glyph:
		G.SHOW:
			if _t >= float(_rule.get("show_each_s", 0.55)):
				if step + 1 < order.size():
					_go(G.SHOW, step + 1)
				else:
					_go(G.WAIT, 0)
		G.WAIT:
			if _t >= float(_rule.get("wait_s", 0.7)):
				_go(G.BURST, 0)
		G.BURST:
			_stab()
			if _t >= float(_rule.get("burst_each_s", 0.9)):
				if step + 1 < order.size():
					_go(G.BURST, step + 1)
				else:
					glyph = G.IDLE


func _stab() -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if _burst_hit or p == null or p.health.is_down() or not spiked(order[step]) or not slab(order[step]).has_point(p.global_position):
		return
	_burst_hit = true
	var hb := p.get_node("Hurtbox") as Hurtbox
	var dir := (p.global_position - slab(order[step]).get_center()).normalized()
	hb.take_hit({"damage": _damage, "dir": dir, "from": slab(order[step]).get_center(), "step": 1, "crit": false, "grade": "normal",
		"push_m": 0.0, "knockdown": false, "attacker": _from, "unblockable": true, "hit_point": hb.get_center()})


# ---- 공격 길 예고와 버려진 방패
func show_lane(from: Vector2, dir: Vector2, length: float, half: float, locked: bool) -> void:
	_lane = [from, dir, length, half, locked]
	queue_redraw()


func clear_lane() -> void:
	_lane = []
	queue_redraw()


func drop_shield(at: Vector2, dir: Vector2) -> void:
	var to := (at + dir * 70.0).clamp(room.position + Vector2(24, 24), room.end - Vector2(24, 24))
	_shields = [at]
	create_tween().tween_method(func(v: Vector2):
		if not _shields.is_empty():
			_shields[0] = v
		queue_redraw(), at, to, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


# ---- 그림
func _draw() -> void:
	draw_set_transform(-position)
	for i in cols * rows:
		_draw_slab(i)
	if not _lane.is_empty():
		var d: Vector2 = _lane[1]
		var s := d.orthogonal() * float(_lane[3])
		var a: Vector2 = _lane[0]
		var b: Vector2 = a + d * float(_lane[2])
		# 돌진 길은 방 밖으로 나가지 않게 자른다
		for k in 40:
			if room.has_point(b):
				break
			b = b.lerp(a, 0.05)
		draw_colored_polygon(PackedVector2Array([a + s, b + s, b - s, a - s]), Color(0.95, 0.25, 0.15, 0.42 if _lane[4] else 0.2))
	for at in _shields:
		draw_set_transform(at - position, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, 18, Color(0.12, 0.1, 0.08))
		draw_circle(Vector2.ZERO, 16, Color(0.6, 0.44, 0.25))
		draw_circle(Vector2.ZERO, 5, Color(0.75, 0.6, 0.38))
		draw_set_transform(Vector2.ZERO)


func _draw_slab(i: int) -> void:
	var r := slab(i).grow(-5.0)
	var showing := glyph == G.SHOW and order[step] == i
	var up := _spike_height(i)
	var line := Color(0.3, 0.24, 0.2, 0.55)
	if showing:
		var k := sin(clampf(_t / float(_rule.get("show_each_s", 0.55)), 0.0, 1.0) * PI)
		draw_rect(r, Color(1.0, 0.82, 0.35, 0.15 + 0.4 * k))
		line = Color(1.0, 0.9, 0.5, 0.6 + 0.4 * k)
	elif up > 0.0:
		draw_rect(r, Color(0.08, 0.06, 0.05, 0.55))  # 열린 틈
		line = Color(0.85, 0.62, 0.32)
	draw_rect(r, line, false, 2.0)
	# 문양: 돌판마다 햇살 수가 다른 해 (3~8개)
	var c := r.get_center()
	draw_arc(c, 20, 0, TAU, 24, line, 3.0)
	for k in 3 + i:
		var d := Vector2.from_angle(TAU * k / float(3 + i) - PI / 2.0)
		draw_line(c + d * 26, c + d * 42, line, 3.0)
	if up > 0.0:
		for y in 6:  # 줄지어 솟은 청동 창살
			for x in 6:
				var at := r.position + Vector2((x + 0.5 + 0.25 * (y % 2 * 2 - 1)) * r.size.x / 6.0, (y + 0.8) * r.size.y / 6.0)
				var tip := at + Vector2(0, -34.0 * up)
				draw_circle(at, 4.0, Color(0.05, 0.04, 0.04))
				draw_line(at, tip, Color(0.12, 0.09, 0.06), 6.0)
				draw_line(at, tip, Color(0.72, 0.5, 0.26), 4.0)
				draw_colored_polygon(PackedVector2Array([tip + Vector2(-5, 1), tip + Vector2(5, 1), tip + Vector2(0, -11)]), Color(0.92, 0.72, 0.42))


## 창살이 솟은 높이 (0~1): 휙 솟아 burst_s 동안 서 있다가, 다치지 않게 된 뒤 스르르 들어간다
func _spike_height(i: int) -> float:
	if glyph != G.BURST or order[step] != i:
		return 0.0
	var hold := float(_rule.get("burst_s", 0.35))
	if _t <= hold:
		return clampf(_t / 0.06, 0.15, 1.0)
	return clampf(1.0 - (_t - hold) / 0.18, 0.0, 1.0)
