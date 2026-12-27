class_name ForestRoad
extends Node2D
## 5장 끝 — 동굴 뒤 숲길 (docs/art/maps/map_ch06.jpg "동굴 뒤 숲길에서"). 서쪽 = 십자가 동굴 공터, 동쪽 = 버들목(6장).
## 갈림목(PartGate)을 지나면 1부가 끝난다: 확인 창 → 오크링 다리가 떠내려가는 장면(BridgeFlood) → 6장.
## 그 뒤에는 서쪽으로 돌아갈 수 없다 (다가가면 까닭을 말한다). 버들목 맵은 아직 없어 동쪽 끝에서 알려 주기만 한다.

@onready var _player: Player = $World/Player
@onready var _gate: PartGate = $PartGate
## 갈림목을 지난 뒤 서는 자리 (갈림목에서 픽셀)
@export var after_gate: Vector2 = Vector2(110, 0)
## 동쪽 끝: 여기에 닿으면 6장 (아직 없음)
@export var east_x: float = 2300.0

var _told_west: bool = false
var _told_east: bool = false


func _ready() -> void:
	_gate.crossed.connect(_on_crossed)
	if PartGate.is_closed(1):
		_enter_part2()
	else:
		QuestTracker.find(get_tree()).track("M05", "GOAL_FOREST_ROAD")
	_player.health.respawn_point = _player.global_position
	MapExit.arrive(self)


func _on_crossed() -> void:
	_player.pose = "climb"
	var fade := ScreenFade.new()
	add_child(fade)
	await fade.to(1.0)
	var s := BridgeFlood.new()
	add_child(s)
	fade.queue_free()
	await s.finished
	GameState.chapter = maxi(GameState.chapter, 6)
	_enter_part2()
	_player.pose = ""
	_player.queue_redraw()
	_player.health.respawn_point = _player.global_position
	MapExit.arrive(self)


## 2부가 시작된 모습: 테오와 일행이 갈림목 너머에 있고, 서쪽은 막혀 있다
func _enter_part2() -> void:
	_player.global_position = _gate.global_position + after_gate
	$World/Bram.global_position = _gate.global_position + after_gate + Vector2(70, 44)
	$World/Pip.global_position = _gate.global_position + after_gate + Vector2(110, 10)
	($World/Bram as TownPerson).enabled = false
	var cam := $FollowCamera as Camera2D
	cam.global_position = _player.global_position
	cam.reset_smoothing()
	$ToCave.queue_free()
	var wall := StaticBody2D.new()  # 되돌아가지 못하게 하는 보이지 않는 벽
	wall.name = "NoReturn"
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(16, 1200)
	shape.shape = box
	wall.add_child(shape)
	wall.position = _gate.global_position
	add_child(wall)
	QuestTracker.find(get_tree()).track("M05", "GOAL_TO_BUDDLEMOK")


func _physics_process(_delta: float) -> void:
	if not PartGate.is_closed(1) or _player.pose != "" or not has_node("NoReturn"):
		return
	var x := _player.global_position.x
	var west := x < _gate.global_position.x + 48.0
	if west and not _told_west:
		SpeechBubble.say(_player, "bark_part1_closed")
	_told_west = west
	var east := x > east_x
	if east and not _told_east:
		Toast.say(get_tree(), tr("TOAST_NEXT_CHAPTER"))
	_told_east = east
