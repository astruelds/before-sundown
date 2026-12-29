@tool
class_name DrainPool
extends Node2D
## 모래받이 바닥의 물 (9장 보스 방, 임시 그림). 위치 = 방 가운데. level 0 = 얕은 물(발목 아래, 걸음 그대로), 1 = 무릎.
## 보스가 배수구를 막으면(block) 천천히 차오르고, 두 배수 손잡이를 다 돌리면(drain) 한꺼번에 빠진다.
## 물이 차면 테오의 걸음이 느려지고 구르기 거리가 짧아진다 (Player·PlayerDodge가 walk_mult·roll_mult를 묻는다).

const GROUP := "drain_pool"

@export var radius: Vector2 = Vector2(360, 260):
	set(v): radius = v; queue_redraw()

var level: float = 0.0
var _rising: bool = false
var _rise_s: float = 14.0
var _slow: float = 0.65
var _short: float = 0.6
var _t: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	if Engine.is_editor_hint():
		return
	var r: Dictionary = GameData.undead_all.get("bosses", {}).get("boss_bloated", {}).get("pattern", {}).get("moves", {}).get("water", {})
	_rise_s = float(r.get("rise_s", _rise_s))
	_slow = float(r.get("walk_mult", _slow))
	_short = float(r.get("roll_mult", _short))


func block() -> void:
	_rising = true


func drain() -> void:
	_rising = false
	create_tween().tween_property(self, "level", 0.0, 0.8)


func reset() -> void:
	_rising = false
	level = 0.0


func is_blocked() -> bool:
	return _rising


func has_at(at: Vector2) -> bool:
	return ((at - global_position) / radius).length() <= 1.0


static func _at(tree: SceneTree, at: Vector2) -> DrainPool:
	var p := tree.get_first_node_in_group(GROUP) as DrainPool
	return p if p and p.level > 0.0 and p.has_at(at) else null


static func walk_mult(tree: SceneTree, at: Vector2) -> float:
	var p := _at(tree, at)
	return lerpf(1.0, p._slow, p.level) if p else 1.0


static func roll_mult(tree: SceneTree, at: Vector2) -> float:
	var p := _at(tree, at)
	return lerpf(1.0, p._short, p.level) if p else 1.0


func _process(delta: float) -> void:
	_t += delta
	if _rising:
		level = minf(1.0, level + delta / _rise_s)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, radius.y / radius.x))
	var r := radius.x
	draw_circle(Vector2.ZERO, r, Color(0.2, 0.3, 0.33, 0.35 + 0.5 * level))
	draw_arc(Vector2.ZERO, r, 0, TAU, 64, Color(0.12, 0.17, 0.2), 4.0)
	# 북쪽 물막이에서 가운데 배수구로 흘러드는 물줄기 (물이 빠진 뒤에도 남는다)
	var far := r * 0.86
	draw_rect(Rect2(-46, -far, 92, far - 20), Color(0.2, 0.36, 0.42, 0.55 * (1.0 - level)))
	for i in 12:
		var y := -far + fmod(_t * 70.0 + i * 41.0, far - 60.0)
		draw_line(Vector2(-40 + i * 7.3, y), Vector2(-40 + i * 7.3, y + 20), Color(0.6, 0.76, 0.78, 0.6 * (1.0 - level)), 2.0)
	draw_circle(Vector2.ZERO, 40, Color(0.1, 0.12, 0.13, 1.0 - level * 0.8))  # 가운데 배수구
	for i in 5:
		draw_line(Vector2(-32 + i * 16, -28), Vector2(-32 + i * 16, 28), Color(0.4, 0.42, 0.45, 1.0 - level * 0.8), 3.0)
	for i in 22:
		var a := i * 2.4
		var d := r * sqrt(fmod(i * 0.618, 1.0)) * 0.94
		var at := Vector2.from_angle(a) * d
		var w := 10.0 + 12.0 * level
		draw_line(at, at + Vector2(w, 0), Color(0.62, 0.74, 0.72, (0.15 + 0.3 * level) * (0.7 + 0.3 * sin(_t * 2.0 + i))), 2.0)
	draw_set_transform(Vector2.ZERO)
