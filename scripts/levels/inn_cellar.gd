class_name InnCellar
extends Node2D
## 9장 역참 여관의 지하 창고 (부 퀘스트 B09B "수로의 쥐"). 어두운 창고에 변이 쥐 떼 여섯. 다 몰아내면 여관 주인에게 알린다.

const QUEST := "B09B"


func _ready() -> void:
	var player := $World/Player as Player
	player.health.respawn_point = player.global_position
	($World/Up as Interactable).interacted.connect(func(_p: Player): MapExit.leave(self, "res://scenes/levels/riven.tscn", "cellar"))
	var fighting := QuestBook.is_active(QUEST) and not QuestBook.is_ready(QUEST)
	var left := int(GameData.get_quest(QUEST).get("count", 6)) - QuestBook.count(QUEST)
	for i in 6:
		var rat := $World.get_node("Rat%d" % i) as Rat
		if not fighting or i >= left:
			rat.queue_free()  # 맡기 전이거나 이미 몰아낸 만큼은 없다
		else:
			_watch(rat)
	MapExit.arrive(self)


func _watch(rat: Rat) -> void:
	rat.fell.connect(func(): QuestBook.add(QUEST))
