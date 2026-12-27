class_name WaterArea
extends StaticBody2D
## 물 (8장 강·연못, 임시 그림). 걸어 들어갈 수 없지만 눈과 던진 것은 지나간다 (10번 충돌 층).
## 맵이 let_block(몸)으로 막을 몸을 정한다. rects = 칸 단위 x, y, 너비, 높이 …

const LAYER := 1 << 9
const CELL := 32.0

@export var rects: PackedInt32Array = PackedInt32Array()

var _time: float = 0.0
var _paint: float = 0.0


func _ready() -> void:
	collision_layer = LAYER
	collision_mask = 0
	add_to_group("water_area")
	for r in areas():
		var s := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = r.size
		s.shape = box
		s.position = r.get_center()
		add_child(s)


static func let_block(body: CollisionObject2D) -> void:
	body.collision_mask |= LAYER


func areas() -> Array[Rect2]:
	var list: Array[Rect2] = []
	for i in range(0, rects.size() - 3, 4):
		list.append(Rect2(rects[i], rects[i + 1], rects[i + 2], rects[i + 3]))
		list[-1] = Rect2(list[-1].position * CELL, list[-1].size * CELL)
	return list


## 이 자리에서 가장 가까운 물까지의 거리 (픽셀, 물 위면 0)
static func distance(tree: SceneTree, at: Vector2) -> float:
	var best := INF
	for w: WaterArea in tree.get_nodes_in_group("water_area"):
		for r in w.areas():
			best = minf(best, at.distance_to(at.clamp(r.position, r.end)))
	return best


func _process(delta: float) -> void:
	_time += delta
	_paint -= delta
	if _paint <= 0.0:
		_paint = 0.12
		queue_redraw()


func _draw() -> void:
	for r in areas():
		draw_rect(r, Color(0.2, 0.42, 0.55))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Color(0.32, 0.26, 0.17))
		var n := int(r.size.x * r.size.y / 5200.0)
		for i in n:  # 잔물결
			var at := r.position + Vector2(fmod(i * 97.3 + _time * 14.0, maxf(1.0, r.size.x - 26.0)), 12.0 + fmod(i * 53.7, maxf(1.0, r.size.y - 18.0)))
			draw_line(at, at + Vector2(20, 0), Color(0.45, 0.66, 0.74, 0.5 + 0.3 * sin(_time * 2.0 + i)), 2.0)
