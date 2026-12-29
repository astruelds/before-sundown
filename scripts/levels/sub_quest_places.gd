class_name SubQuestPlaces
extends RefCounted
## 부 퀘스트를 맡기는 사람과 할 일의 자리 (맵마다). 맵의 _ready에서 SubQuestPlaces.fill(self, "맵 이름")을 부른다.
## 자리는 칸(32px) 단위. 글과 보상은 data/quests.json sub_quests.


static func fill(level: Node, map: String) -> void:
	var world := level.get_node("World") as Node2D
	match map:
		"oakring":
			_put(world, QuestGiver.make("B04", "Warden", Vector2(42.4, 25.4) * 32, Color(0.5, 0.42, 0.55)))
			var i := 0
			for at: Vector2 in [Vector2(52.0, 25.0), Vector2(53.6, 24.2), Vector2(55.0, 25.6)]:
				_put(world, QuestSpot.make("B04", "wounded", at * 32, i))
				i += 1
		"oakring_after":  # 4장이 끝난 뒤의 오크링: 묘지기와 묘지
			_put(world, QuestGiver.make("B05", "Gravedigger", Vector2(63.6, 25.2) * 32, Color(0.36, 0.36, 0.4)))
			for x in 3:
				for y in 2:
					if x == 1 and y == 1:
						continue
					var g := ColorProp.new()
					g.shape = ColorProp.Shape.GRAVE
					g.body_size = Vector2(34, 40)
					g.body_color = Color(0.4, 0.3, 0.2)
					g.top_color = Color(0.62, 0.62, 0.6)
					g.position = Vector2(65.5 + 2.0 * x, 23.4 + 2.4 * y) * 32
					_put(world, g)
			_put(world, QuestSpot.make("B05", "grave", Vector2(67.5, 25.8) * 32, 0))
		"buddlemok":
			_put(world, QuestGiver.make("B06", "Tanner", Vector2(25.9, 21.0) * 32, Color(0.6, 0.4, 0.26)))
		"dark_forest":
			var i := 0
			for at: Vector2 in [Vector2(31.5, 12.5), Vector2(16.5, 27.5), Vector2(47.0, 27.0), Vector2(75.5, 27.5)]:
				_put(world, QuestSpot.make("B07", "trap", at * 32, i))
				i += 1
		"river_ferry":
			var m := QuestGiver.make("B08", "ChildMother", Vector2(69.5, 33.0) * 32, Color(0.62, 0.42, 0.44))
			_put(world, m)
			var h := HiddenChild.new()
			h.name = "HiddenChild"
			h.world = world
			h.player = level.get("player")
			h.mother = m
			h.position = Vector2(23.0, 36.0) * 32
			_put(world, h)


static func _put(world: Node2D, n: Node2D) -> void:
	world.add_child(n)
