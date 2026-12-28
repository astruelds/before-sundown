class_name StonePickup
extends Interactable
## 길가의 돌 (throwables.json throw_stone: "들판·길가에서 줍기 (G)"). G로 주우면 퀵슬롯 5번(던질 것)에 하나 들어간다 (최대 stack 20).
## 시험 맵 만들기(script 모드)에서도 쓰므로 Autoload는 이름 대신 /root/에서 찾는다.

@export var amount: int = 1


func _init() -> void:
	kind = "gear"
	label_key = "PROMPT_PICK_UP"
	prompt_offset = Vector2(0, -36)


func _auto(n: String) -> Node:
	return get_node("/root/" + n)


func _draw() -> void:
	draw_circle(Vector2(0, -3), 6, Color(0, 0, 0, 0.25))
	draw_circle(Vector2(-2, -5), 5, Color(0.16, 0.12, 0.09))
	draw_circle(Vector2(-2, -5), 4, Color(0.6, 0.58, 0.54))
	draw_circle(Vector2(4, -3), 3.5, Color(0.16, 0.12, 0.09))
	draw_circle(Vector2(4, -3), 2.5, Color(0.5, 0.48, 0.45))


func _on_interact(_player: Player) -> void:
	var gs := _auto("GameState")
	var item: Dictionary = _auto("GameData").get_throwable("throw_stone")
	var e: Dictionary = gs.quick_items.get("5", {})
	if e.get("id", "throw_stone") != "throw_stone":
		print("5번 칸에 다른 던질 것이 있다")
		return
	var have := int(e.get("count", 0))
	var top := int(item.get("stack", 20))
	if have >= top:
		print("돌을 더 들 수 없다 (%d개)" % top)
		return
	gs.quick_items["5"] = {"id": "throw_stone", "count": mini(top, have + amount)}
	SfxCue.play(get_parent(), global_position, "pickup_item")
	ParticleFx.burst(get_parent(), global_position + Vector2(0, -8), "pickup_glint")
	print("돌 주움: %d개" % gs.quick_items["5"]["count"])
	queue_free()
