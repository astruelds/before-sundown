class_name RescueScene
extends Node
## 5장 끝 — 아이 둘을 데리고 동굴 밖으로 나온 장면 (docs/script_review.md 5장).
##   ① 아이들이 엄마 품으로 달려간다 ② 테오가 빌린 목걸이를 돌려주려 하지만 엄마가 선물로 준다 (성물의 힘을 더하는 장신구가 된다) ③ 퀘스트 M05 완료

signal finished
signal _talked

const NECKLACE := "neck_ancient_cross"

@export var kid_mps: float = 4.5
@export var walk_mps: float = 2.6

var player: Player
var pip: TownPerson
var kids: Array[TownPerson] = []
var mothers: Array[TownPerson] = []


## 엄마 곁에 선 아이의 자리
static func beside(mother: Node2D) -> Vector2:
	return mother.global_position + Vector2(20, 8)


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
	for i in kids.size():
		var to := beside(mothers[i])
		longest = maxf(longest, kids[i].global_position.distance_to(to) / (kid_mps * NoiseBus.METER))
		_move(kids[i], to, kid_mps)
	await get_tree().create_timer(longest + 0.3, false).timeout
	await _talk("ch5_rescue_hug")
	_move(pip, mothers[0].global_position + Vector2(96, 66), walk_mps)  # 핍은 한 걸음 뒤에서 지켜본다
	await _move(player, mothers[0].global_position + Vector2(58, 34), walk_mps).finished
	await _talk("ch5_rescue_necklace")
	# 빌린 물건에서 테오의 것으로: 목걸이가 한 번 희미하게 빛난다
	GameState.equipment["accessory"] = {"id": NECKLACE}
	GameState.equipment_changed.emit()
	SfxCue.play(player.get_parent(), player.global_position, "relic_glow")
	ParticleFx.burst(player.get_parent(), player.global_position + Vector2(0, -36), "pickup_glint")
	Toast.say(get_tree(), tr("TOAST_NECKLACE_GIFT").replace("{name}", GameData.item_name(NECKLACE)))
	await get_tree().create_timer(0.9, false).timeout
	await _talk("ch5_rescue_thanks")
	# 엄마가 아이를 데리고 돌아선다
	_move(kids[0], kids[0].global_position + Vector2(46, 20), 1.6)
	await _move(mothers[0], mothers[0].global_position + Vector2(34, 18), 1.6).finished
	await _talk("ch5_rescue_secret")
	GameState.flags[LostChildren.FLAG] = "home"
	player.pose = ""
	player.queue_redraw()
	finished.emit()
	queue_free()
