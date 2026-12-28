class_name JarPickup
extends Interactable
## 갈대밭에 굴러다니는 항아리 (8장). G로 주우면 던질 것 칸(5번)에 들어가고 T로 던진다. 전에 들고 있던 돌은 다 던지면 돌아온다.

const ITEM := "throw_jar"


func _init() -> void:
	kind = "gear"
	label_key = "PROMPT_PICK_UP"
	prompt_offset = Vector2(0, -40)


func _on_interact(_p: Player) -> void:
	var now: Dictionary = GameState.quick_items.get("5", {})
	if str(now.get("id", "")) == ITEM:
		now["count"] = int(now.get("count", 0)) + 1
	else:
		GameState.flags["jar_swapped"] = now.duplicate()
		GameState.quick_items["5"] = {"id": ITEM, "count": 1}
	Toast.say(get_tree(), tr("TOAST_GOT_JAR"))
	SfxCue.play(get_parent(), global_position, "pickup_item")
	ParticleFx.burst(get_parent(), global_position + Vector2(0, -8), "pickup_glint")
	queue_free()


## 항아리를 다 던졌거나 이 맵을 떠난다: 돌을 되돌린다
static func give_back() -> void:
	if GameState.flags.has("jar_swapped"):
		GameState.quick_items["5"] = GameState.flags["jar_swapped"]
		GameState.flags.erase("jar_swapped")


func _draw() -> void:
	draw_circle(Vector2(0, -2), 9, Color(0, 0, 0, 0.25))
	draw_circle(Vector2(0, -9), 9, Color(0.2, 0.12, 0.08))
	draw_circle(Vector2(0, -9), 8, Color(0.7, 0.42, 0.28))
	draw_rect(Rect2(-5, -21, 10, 5), Color(0.6, 0.35, 0.22))
