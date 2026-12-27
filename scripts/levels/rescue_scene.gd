class_name RescueScene
extends Node
## 5장 끝 — 아이 셋을 데리고 동굴 밖으로 나온 장면 (docs/script_review.md 5장).
##   ① 아이들이 엄마 품으로 달려간다 ② 테오가 빌린 목걸이를 아이 목에 걸어 준다 ③ 퀘스트 M05 완료

signal finished
signal _talked

@export var kid_mps: float = 4.5
@export var walk_mps: float = 2.6

var player: Player
var kids: Array[TownPerson] = []
var mothers: Array[TownPerson] = []


## 엄마 곁에 선 아이의 자리
static func beside(mother: Node2D) -> Vector2:
	return mother.global_position + Vector2(20, 8)


## 아이 목에 걸린 작은 은 십자가
static func hang_cross(kid: TownPerson) -> void:
	var c := Node2D.new()
	c.position = Vector2(0, -kid.tall * 0.5)
	c.draw.connect(func():
		var silver := Color(0.92, 0.94, 1.0)
		c.draw_line(Vector2(0, -5), Vector2(0, 6), silver, 2.0)
		c.draw_line(Vector2(-4, -2), Vector2(4, -2), silver, 2.0))
	kid.add_child(c)


func _ready() -> void:
	_run()


func _talk(id: String) -> void:
	DialogBox.play(get_tree(), id, func(): _talked.emit())
	await _talked


func _move(who: Node2D, to: Vector2, mps: float) -> Tween:
	var t := create_tween()
	t.tween_property(who, "global_position", to, maxf(0.05, who.global_position.distance_to(to) / (mps * NoiseBus.METER)))
	return t


func _run() -> void:
	player.pose = "climb"
	player.velocity = Vector2.ZERO
	await get_tree().create_timer(0.9, false).timeout
	var longest := 0.0
	for i in 3:
		var to := beside(mothers[i])
		longest = maxf(longest, kids[i].global_position.distance_to(to) / (kid_mps * NoiseBus.METER))
		_move(kids[i], to, kid_mps)
	await get_tree().create_timer(longest + 0.3, false).timeout
	await _talk("ch5_rescue_hug")
	await _move(player, mothers[0].global_position + Vector2(58, 34), walk_mps).finished
	await _talk("ch5_rescue_necklace")
	# 빌린 물건은 여기서 돌려준다
	if GameState.equipment["accessory"].get("borrowed", false):
		GameState.equipment["accessory"] = {}
		GameState.equipment_changed.emit()
	hang_cross(kids[0])
	await _talk("ch5_rescue_thanks")
	GameState.flags[LostChildren.FLAG] = "home"
	player.pose = ""
	player.queue_redraw()
	finished.emit()
	queue_free()
