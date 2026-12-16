class_name HouseDoor
extends Interactable
## 여닫는 문 (2026-12-16, 실내 빛 시험). G로 열고 닫는다.
## - 닫히면 문 몸(StaticBody2D)이 1번 층(world): 지나갈 수 없고 빛·시야도 막는다 (light_seen_by_los.blocked_by closed_door)
## - 열리면 몸이 꺼진다: 지나갈 수 있고 빛이 새어 나간다 (leaks_through open_door)
## - 여닫을 때 삐걱 소리 (creak_m)
## 시험 맵 만들기(script 모드)에서도 쓰므로 Autoload는 이름 대신 /root/에서 찾는다.

@export var is_open: bool = false
## 문 크기 (픽셀): 가로 = 문 폭, 세로 = 그림 높이
@export var door_size: Vector2 = Vector2(32, 48)
## 여닫는 소리 (미터)
@export var creak_m: float = 2.0

var _body: StaticBody2D
var _shape: CollisionShape2D


func _init() -> void:
	kind = "chest"
	label_key = "PROMPT_OPEN"
	prompt_offset = Vector2(0, -60)


func _ready() -> void:
	super._ready()
	_body = StaticBody2D.new()
	_body.name = "Body"
	_body.collision_layer = 1
	_body.collision_mask = 0
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(door_size.x, 12)
	_shape.shape = r
	_shape.position = Vector2(0, -6)
	_body.add_child(_shape)
	add_child(_body)
	_apply()


func get_label() -> String:
	return tr("PROMPT_CLOSE" if is_open else "PROMPT_OPEN")


func _on_interact(_player: Player) -> void:
	is_open = not is_open
	_apply()
	var nb := get_node_or_null("/root/NoiseBus")
	if nb:
		nb.make_noise(global_position, creak_m)
	print("문: %s" % ("열림" if is_open else "닫힘"))


func _apply() -> void:
	if _shape:
		_shape.set_deferred("disabled", is_open)
	queue_redraw()


func _draw() -> void:
	var w := door_size.x
	var h := door_size.y
	var outline := Color(0.16, 0.12, 0.09)
	if is_open:
		# 열린 문: 왼쪽 경첩에 붙어 안쪽으로 젖혀진 얇은 판
		draw_rect(Rect2(-w / 2, -h, 6, h), outline)
		draw_rect(Rect2(-w / 2 + 1, -h + 1, 4, h - 2), Color(0.5, 0.33, 0.18))
		return
	draw_rect(Rect2(-w / 2, -h, w, h), outline)
	draw_rect(Rect2(-w / 2 + 1, -h + 1, w - 2, h - 2), Color(0.5, 0.33, 0.18))
	draw_line(Vector2(-w / 2 + 1, -h * 0.55), Vector2(w / 2 - 1, -h * 0.55), outline, 1.0)
	draw_circle(Vector2(w / 2 - 6, -h * 0.45), 2, Color(0.85, 0.75, 0.4))
