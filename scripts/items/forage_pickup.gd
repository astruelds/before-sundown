class_name ForagePickup
extends Interactable
## 들판·숲에서 G로 줍는 재료 (2026-12-16, materials.json forage_ko). 나뭇가지는 한 곳에 1~3개.
## 주우면 가방에 들어간다 (GameState.bag_add). 가방에 자리가 모자라면 들어가는 만큼만 줍고 나머지는 남는다.
## 시험 맵 만들기(script 모드)에서도 쓰므로 Autoload는 이름 대신 /root/에서 찾는다.

## 주울 재료 id (materials.json): branch 나뭇가지, cloth 천
@export var item_id: String = "branch"
## 한 곳에서 나오는 개수 (주울 때 이 사이에서 정함)
@export var min_count: int = 1
@export var max_count: int = 3


func _init() -> void:
	kind = "gear"
	label_key = "PROMPT_PICK_UP"
	prompt_offset = Vector2(0, -36)


func _auto(n: String) -> Node:
	return get_node("/root/" + n)


## 임시 그림: 나뭇가지 = 갈색 가지 몇 개, 천 = 접힌 베 조각
func _draw() -> void:
	draw_circle(Vector2(0, -2), 8, Color(0, 0, 0, 0.22))
	var line := Color(0.12, 0.08, 0.05)
	if item_id == "cloth" or item_id.ends_with("_hide"):
		draw_rect(Rect2(-9, -10, 18, 10), line)
		draw_rect(Rect2(-8, -9, 16, 8), Color(0.82, 0.76, 0.62) if item_id == "cloth" else Color(0.5, 0.36, 0.24))
		draw_line(Vector2(-8, -5), Vector2(8, -5), Color(0.66, 0.6, 0.48), 1.0)
		return
	if item_id == "bronze_scrap":  # 푸른 녹이 슨 청동 조각
		for pts: Array in [[Vector2(-10, -2), Vector2(-6, -10), Vector2(1, -4)], [Vector2(0, -1), Vector2(6, -9), Vector2(11, -3)]]:
			draw_colored_polygon(PackedVector2Array(pts), Color(0.75, 0.53, 0.28))
			draw_polyline(PackedVector2Array(pts + [pts[0]]), line, 1.5)
			draw_circle(pts[1] + Vector2(0, 4), 1.5, Color(0.35, 0.62, 0.52))
		return
	if item_id.begins_with("food_"):  # 고기: 붉은 덩이 + 흰 뼈
		draw_line(Vector2(4, -6), Vector2(12, -9), Color(0.92, 0.9, 0.84), 3.0)
		draw_circle(Vector2(-2, -6), 7, line)
		draw_circle(Vector2(-2, -6), 6, Color(0.72, 0.28, 0.26))
		return
	var wood := Color(0.52, 0.36, 0.2)
	for s: Array in [[Vector2(-10, -3), Vector2(9, -7)], [Vector2(-8, -8), Vector2(10, -2)], [Vector2(-3, -10), Vector2(2, 0)]]:
		draw_line(s[0], s[1], line, 4.0)
		draw_line(s[0], s[1], wood, 2.0)


func _on_interact(_player: Player) -> void:
	var n := randi_range(min_count, max_count)
	var left := maxi(0, n - int(_auto("GameState").bag_room(item_id)))
	if left > 0:
		min_count = left  # 못 담은 것은 여기 그대로 (다시 눌러도 새로 뽑지 않는다)
		max_count = left
		n -= left
		Toast.say(get_tree(), tr("TOAST_BAG_FULL"))
		if n <= 0:
			return
	_auto("GameState").bag_add(item_id, n)
	SfxCue.play(get_parent(), global_position, "pickup_soft")
	ParticleFx.burst(get_parent(), global_position + Vector2(0, -8), "pickup_glint")
	var nm := str(_auto("GameData").item_name(item_id))
	Toast.say(get_tree(), "%s +%d" % [nm, n])
	print("%s %d개 주움 (가방 %d)" % [nm, n, _auto("GameState").bag_count(item_id)])
	if left <= 0:
		queue_free()
