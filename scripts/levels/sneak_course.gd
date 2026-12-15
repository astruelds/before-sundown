@tool
class_name SneakCourse
extends Node2D
## 잠입 연습 마당 (1-12-1 5단계): 출발 자리에서 깃발까지, 순찰하는 망자에게 들키지 않고 지나가 보는 시험.
## - 출발 자리(start_rect) 안에 서면 준비. 밖으로 나가면 시작.
## - 시작한 뒤 이 마당의 망자(무리 "sneak_guard") 하나라도 붉은 눈(추격)이 되면 실패 → 출발 자리로 돌아가면 다시.
## - 들키지 않고 깃발 자리(goal_rect)에 닿으면 성공.
## 결과는 화면 위 가운데에 글자로 잠깐 보인다 (번역 키 SNEAK_*). 그림은 임시 네모.

## 출발 자리 / 깃발 자리 (이 노드 기준 좌표, 픽셀)
@export var start_rect: Rect2 = Rect2(0, 0, 96, 160)
@export var goal_rect: Rect2 = Rect2(544, 0, 96, 160)
## 순찰 길: 무리 "sneak_guard" 망자에게 이름 순서대로 하나씩 준다 (세상 좌표 점들)
@export var guard_routes: Array[PackedVector2Array] = []
## 결과 글자를 보여 주는 시간 (초)
@export var message_s: float = 3.0
## 바닥 표시 색 (임시)
@export var start_color: Color = Color(0.45, 0.6, 0.85, 0.35)
@export var goal_color: Color = Color(0.95, 0.8, 0.3, 0.35)

enum Run { IDLE, READY, RUNNING, CLEAR, FAIL }
var run: Run = Run.IDLE
var _player: Node2D
var _label: Label
var _msg_left: float = 0.0


func _ready() -> void:
	# 바닥 표시: 맵에서 World(캐릭터·소품) 앞 순서에 놓여 그 아래에 그려진다
	if Engine.is_editor_hint():
		return
	_give_routes.call_deferred()
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_label.position.y = 150
	_label.add_theme_font_size_override("font_size", 30)
	_label.add_theme_constant_override("outline_size", 8)
	_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.12))
	_label.visible = false
	layer.add_child(_label)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _msg_left > 0.0:
		_msg_left -= delta
		if _msg_left <= 0.0:
			_label.visible = false
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		if _player == null:
			return
	var at := to_local(_player.global_position)
	if start_rect.has_point(at):
		if run != Run.READY:
			run = Run.READY
			_say("SNEAK_READY", Color(0.8, 0.9, 1.0))
		return
	match run:
		Run.READY:
			run = Run.RUNNING
			_say("SNEAK_GO", Color.WHITE)
		Run.RUNNING:
			if _anyone_alerted():
				run = Run.FAIL
				_say("SNEAK_FAIL", Color(1.0, 0.45, 0.4))
			elif goal_rect.has_point(at):
				run = Run.CLEAR
				_say("SNEAK_CLEAR", Color(1.0, 0.85, 0.35))


## 순찰 길 나눠 주기: 망자를 이름 순서로 세워 각자 길을 준다
func _give_routes() -> void:
	var guards := get_tree().get_nodes_in_group("sneak_guard")
	guards.sort_custom(func(a: Node, b: Node) -> bool: return String(a.name) < String(b.name))
	for i in mini(guards.size(), guard_routes.size()):
		guards[i].set("patrol_points", guard_routes[i])


## 이 마당의 망자 중 붉은 눈(추격)인 것이 있나
func _anyone_alerted() -> bool:
	for g in get_tree().get_nodes_in_group("sneak_guard"):
		if g.has_method("awareness") and g.awareness() == "alerted":
			return true
	return false


func _say(key: String, col: Color) -> void:
	print("잠입 연습: ", tr(key))
	_label.text = tr(key)
	_label.add_theme_color_override("font_color", col)
	_label.visible = true
	_msg_left = message_s


func _draw() -> void:
	draw_rect(start_rect, start_color)
	draw_rect(goal_rect, goal_color)
	# 깃발 (임시): 깃대 + 세모 천
	var base := goal_rect.get_center() + Vector2(0, 20)
	draw_rect(Rect2(base + Vector2(-2, -70), Vector2(4, 70)), Color(0.4, 0.28, 0.18))
	draw_colored_polygon(PackedVector2Array([base + Vector2(2, -70), base + Vector2(34, -58), base + Vector2(2, -46)]), Color(0.85, 0.2, 0.2))
