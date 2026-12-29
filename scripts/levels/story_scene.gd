class_name StoryScene
extends Node
## 이야기 장면의 공통 도구 (6장부터). 장면마다 이것을 물려받아 _run()에 순서대로 적는다.
##   lock/unlock = 테오를 못 움직이게/다시 움직이게, talk = 대화창, say = 말풍선, move = 걸어가기, wait = 기다리기, fade = 어둡게/밝게

## lock()부터 unlock()·done()까지 이 무리에 든다 → 그동안 배경 음악을 줄인다 (PlaceMusic)
const GROUP := "story_now"

signal finished
signal _talked

var player: Player
var world: Node2D
var _fade: ScreenFade


func lock() -> void:
	add_to_group(GROUP)
	player.pose = "climb"
	player.velocity = Vector2.ZERO
	player.queue_redraw()


func unlock() -> void:
	if is_in_group(GROUP):
		remove_from_group(GROUP)
	player.pose = ""
	player.queue_redraw()


func talk(id: String) -> void:
	DialogBox.play(get_tree(), id, func(): _talked.emit())
	await _talked


func wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func move(who: Node2D, to: Vector2, mps: float) -> Tween:
	var t := create_tween()
	t.tween_property(who, "global_position", to, maxf(0.05, who.global_position.distance_to(to) / (mps * NoiseBus.METER)))
	return t


func fade(to: float) -> void:
	if _fade == null:
		_fade = ScreenFade.new()
		add_child(_fade)
	await _fade.to(to)


func person(id: String, at: Vector2, col: Color, armed: bool = false, tall: float = 60.0) -> TownPerson:
	var p := TownPerson.new()
	p.name = id
	p.can_talk = false
	p.armed = armed
	p.body_color = col
	p.tall = tall
	p.position = at
	world.add_child(p)
	return p


func done() -> void:
	finished.emit()
	queue_free()
