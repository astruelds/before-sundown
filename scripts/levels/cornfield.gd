class_name Cornfield
extends Node2D
## 8장 앞 — 옥수수밭 (docs/script_review.md 8장). 서쪽 = 어둠숲, 동쪽 = 강가 나루. 발리의 신호를 따라 몰래 지나간다.

@onready var player: Player = $World/Player
@onready var bram: Companion = $World/Bram
@onready var pip: Companion = $World/Pip


func _enter_tree() -> void:
	GameState.chapter = maxi(GameState.chapter, 8)
	if not GameState.quests.has("M08"):
		GameState.quests["M08"] = {"goal": 0, "stage": "corn"}


func _ready() -> void:
	if SceneRouter.last_entrance == "east":
		player.global_position = ($ToFerry as Node2D).global_position + Vector2(-90, 0)
	bram.place(player.global_position + Vector2(-50, 6))
	pip.place(player.global_position + Vector2(-90, -4))
	$Bali.global_position = player.global_position + Vector2(30, 14)
	player.health.respawn_point = player.global_position
	var st: Dictionary = GameState.quests["M08"]
	if str(st.get("stage", "corn")) == "corn":
		QuestTracker.find(get_tree()).track("M08", "GOAL_CORN")
	MapExit.arrive(self)
	if not GameState.flags.has("corn_talk"):
		GameState.flags["corn_talk"] = true
		await get_tree().create_timer(0.7).timeout
		DialogBox.play(get_tree(), "ch8_corn")
