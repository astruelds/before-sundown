@tool
class_name GearStand
extends Interactable
## 고대 무기고의 돌 받침 (임시 그림): 위에 놓인 무기나 방패를 G로 챙긴다. 한 번 챙기면 다시 생기지 않는다.

## data/weapons.json 또는 shields.json의 id
@export var item_id: String = "bronze_sword_1h":
	set(v): item_id = v; queue_redraw()


func _init() -> void:
	kind = "gear"
	label_key = "PROMPT_PICK_UP"
	prompt_offset = Vector2(0, -70)


func _flag() -> String:
	return "took_armory_" + item_id


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		enabled = not GameState.flags.get(_flag(), false)


func _on_interact(_player: Player) -> void:
	if GameState.bag_room(item_id) <= 0:
		Toast.say(get_tree(), tr("TOAST_BAG_FULL"))
		return
	GameState.bag_add(item_id)
	GameState.flags[_flag()] = true
	enabled = false
	Toast.say(get_tree(), "%s +1" % GameData.item_name(item_id))
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-24, -22, 48, 22), Color(0.4, 0.36, 0.33))
	draw_rect(Rect2(-24, -30, 48, 10), Color(0.52, 0.47, 0.43))
	draw_rect(Rect2(-24, -30, 48, 30), Color(0.13, 0.11, 0.1), false, 2.0)
	if not Engine.is_editor_hint() and not enabled:
		return
	var bronze := Color(0.78, 0.56, 0.3)
	var wood := Color(0.5, 0.35, 0.2)
	var c := Vector2(0, -38)
	if item_id.begins_with("shield"):
		draw_circle(c, 17, Color(0.13, 0.11, 0.1))
		draw_circle(c, 15, wood)
		draw_circle(c, 5, Color(0.72, 0.6, 0.45))
	elif "sword" in item_id:
		draw_line(c + Vector2(-20, 6), c + Vector2(-10, 3), wood, 5.0)
		draw_line(c + Vector2(-10, 3), c + Vector2(22, -7), bronze, 6.0)
		draw_line(c + Vector2(-12, -4), c + Vector2(-8, 10), bronze.darkened(0.2), 4.0)
	else:
		draw_line(c + Vector2(-20, 6), c + Vector2(18, -6), wood, 5.0)
		var head := Vector2(12, 20) if "axe" in item_id else Vector2(18, 16)
		draw_rect(Rect2(c + Vector2(14, -6) - head / 2, head), bronze)
