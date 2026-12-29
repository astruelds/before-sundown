@tool
class_name QuestSpot
extends Interactable
## 부 퀘스트에서 G로 한 번 하는 자리 (임시 그림). look = wounded 다친 사람 / trap 남은 덫 / grave 이름표를 묻을 무덤.
## 한 자리는 한 번만 (GameState.flags에 적어 다시 와도 그대로). 하고 나면 장부의 수가 하나 는다.
## 덫은 밟으면 다친다. 살살 다가가 G로 해체한다.

@export var quest: String = ""
@export_enum("wounded", "trap", "grave") var look: String = "wounded"
## 덫이 물리는 거리 (픽셀)와 다치는 HP. 시험값
@export var bite_px: float = 15.0
@export var bite_damage: float = 8.0
## 하는 데 걸리는 시간 (초)
@export var work_s: float = 0.8

var _snapped: bool = false   # 밟혀서 닫힌 덫
var _busy: bool = false


static func make(id: String, what: String, at: Vector2, n: int) -> QuestSpot:
	var s := QuestSpot.new()
	s.quest = id
	s.look = what
	s.position = at
	s.name = "Spot_%s_%d" % [id, n]
	return s


func _init() -> void:
	kind = "gear"
	prompt_offset = Vector2(0, -44)


func _ready() -> void:
	super._ready()
	label_key = {"wounded": "PROMPT_BANDAGE", "trap": "PROMPT_DISARM", "grave": "PROMPT_BURY"}[look]


func _flag() -> String:
	return "spot_" + String(name)


func is_used() -> bool:
	return GameState.flags.get(_flag(), false)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	enabled = not is_used() and not _busy and QuestBook.is_active(quest) and (look != "grave" or QuestBook.is_ready(quest))
	if look != "trap" or _snapped or is_used():
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and p.pose == "" and p.global_position.distance_to(global_position) <= bite_px:
		_snap(p)


func _snap(p: Player) -> void:
	_snapped = true
	queue_redraw()
	SfxCue.play(get_parent(), global_position, "lock_click")
	for hb in get_tree().get_nodes_in_group("hurtbox"):
		if hb.get_parent() == p:
			hb.take_hit({"damage": bite_damage, "dir": Vector2.UP, "from": global_position, "step": 1, "crit": false,
				"grade": "normal", "unblockable": true, "hit_point": p.global_position + Vector2(0, -8)})


func _on_interact(player: Player) -> void:
	_busy = true
	player.pose = "climb"
	player.velocity = Vector2.ZERO
	await get_tree().create_timer(work_s, false).timeout
	player.pose = ""
	player.queue_redraw()
	GameState.flags[_flag()] = true
	_busy = false
	SfxCue.play(get_parent(), global_position, "pickup_soft")
	queue_redraw()
	if look == "grave":
		var q := GameData.get_quest(quest)
		GameState.bag_take(str(q["item"]), int(q["count"]))
		DialogBox.play(get_tree(), str(q.get("thanks", "")), func(): QuestBook.finish_sub(quest))
	else:
		if look == "wounded":
			SpeechBubble.say(self, "bark_wounded_thanks")
		QuestBook.add(quest)


func _draw() -> void:
	var line := Color(0.15, 0.1, 0.08)
	var used := not Engine.is_editor_hint() and is_used()
	match look:
		"wounded":  # 벽에 기대앉은 사람
			draw_rect(Rect2(-12, -24, 24, 24), Color(0.52, 0.46, 0.38))
			draw_rect(Rect2(-12, -24, 24, 24), line, false, 1.0)
			draw_rect(Rect2(-6, -6, 26, 7), Color(0.4, 0.34, 0.3))
			draw_circle(Vector2(0, -32), 10, Color(0.9, 0.76, 0.62))
			if used:
				draw_rect(Rect2(-10, -38, 20, 5), Color(0.95, 0.94, 0.9))
				draw_rect(Rect2(-12, -18, 24, 5), Color(0.95, 0.94, 0.9))
			else:
				draw_circle(Vector2(5, -15), 4, Color(0.62, 0.14, 0.14))
		"trap":
			if used:
				return
			var iron := Color(0.58, 0.58, 0.62)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35 if _snapped else 0.6))
			draw_arc(Vector2.ZERO, 14, 0, TAU, 24, line, 5.0)
			draw_arc(Vector2.ZERO, 14, 0, TAU, 24, iron, 3.0)
			for i in 10:
				var d := Vector2.RIGHT.rotated(TAU * i / 10)
				draw_line(d * 13, d * 7, iron, 2.5)
			draw_set_transform(Vector2.ZERO)
		"grave":
			draw_circle(Vector2(0, -2), 14, Color(0.33, 0.24, 0.16))
			if used:
				draw_rect(Rect2(-3, -30, 6, 28), Color(0.55, 0.42, 0.28))
				draw_rect(Rect2(-10, -24, 20, 6), Color(0.55, 0.42, 0.28))
