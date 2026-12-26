@tool
class_name BoarFence
extends StaticBody2D
## 촌장 집 통나무 울타리 한 칸 (6장). 멧돼지가 돌진하다 박으면 금이 간다.
## 낮에 박힌 횟수로 밤 수성전에서 지킬 틈 수가 정해진다 (quests.json siege_buddlemok.day.fence_hits_to_gaps).

signal cracked(total: int)

@export var size: Vector2 = Vector2(20, 120):
	set(v): size = v; queue_redraw()
@export var tall: float = 34.0

var hits: int = 0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("boar_fence")
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	cs.position = Vector2(0, -size.y / 2.0)
	add_child(cs)


func hit(n: int) -> void:
	hits += n
	queue_redraw()
	cracked.emit(total_hits(get_tree()))
	print("울타리에 박힘: 모두 %d번 → 밤에 지킬 틈 %d곳" % [total_hits(get_tree()), gaps(get_tree())])


static func total_hits(tree: SceneTree) -> int:
	var sum := 0
	for f in tree.get_nodes_in_group("boar_fence"):
		sum += (f as BoarFence).hits
	return sum


static func gaps(tree: SceneTree) -> int:
	var rule: Dictionary = GameData.quests_all.get("siege_buddlemok", {}).get("day", {}).get("fence_hits_to_gaps", {})
	var n := total_hits(tree)
	return int(rule.get(str(n), rule.get("2_or_more", 2)))


func _draw() -> void:
	var wood := Color(0.5, 0.36, 0.22)
	var y := -size.y
	while y < 0.0:
		draw_rect(Rect2(-size.x / 2, y - tall, size.x, tall + 14), wood)
		draw_rect(Rect2(-size.x / 2, y - tall, size.x, tall + 14), wood.darkened(0.5), false, 1.0)
		y += 14.0
	for i in mini(hits, 4):  # 금
		var c := Vector2(-size.x * 0.4, -size.y * (0.3 + 0.15 * i) - tall * 0.5)
		draw_polyline(PackedVector2Array([c, c + Vector2(6, 9), c + Vector2(3, 17), c + Vector2(12, 28)]), Color(0.08, 0.05, 0.03), 2.0)
