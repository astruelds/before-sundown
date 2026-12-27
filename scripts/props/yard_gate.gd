class_name YardGate
extends Interactable
## 촌장 집 울타리 문 (6장, 임시 색 네모). 이 노드의 위치 = 문 발밑 가운데. 마당은 북쪽, 마을 길은 남쪽.
## 평소에는 닫혀 있고, 쪽문이 있어 G를 누르면 테오가 반대쪽으로 들어가거나 나온다 (망자·짐승은 못 지나간다).

@export var size: Vector2 = Vector2(116, 20)
## 테오가 드나드는 자리 (문에서 위·아래로, 픽셀)
@export var step_px: float = 44.0

## 쪽문으로 드나들 수 있나. 아니면 두드리기만 한다 (interacted 시그널)
var passable: bool = false:
	set(v):
		passable = v
		label_key = "PROMPT_GATE" if v else "PROMPT_KNOCK"
## 활짝 열린 모습 (장면용)
var opened: bool = false:
	set(v):
		opened = v
		queue_redraw()
var _busy: bool = false


func _init() -> void:
	kind = "gate"
	label_key = "PROMPT_KNOCK"
	prompt_offset = Vector2(0, -78)


func _ready() -> void:
	super._ready()
	var b := StaticBody2D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = Vector2(0, -size.y / 2.0)
	b.add_child(cs)
	add_child(b)


func inside_spot() -> Vector2:
	return global_position + Vector2(0, -step_px)


func outside_spot() -> Vector2:
	return global_position + Vector2(0, step_px)


func _on_interact(p: Player) -> void:
	if not passable or _busy or p.pose != "":
		return
	_busy = true
	p.pose = "climb"
	p.velocity = Vector2.ZERO
	opened = true
	var to := inside_spot() if p.global_position.y > global_position.y else outside_spot()
	var t := create_tween()
	t.tween_property(p, "global_position", to, 0.35)
	await t.finished
	opened = false
	p.pose = ""
	p.queue_redraw()
	_busy = false


func _draw() -> void:
	var wood := Color(0.46, 0.32, 0.19)
	for x: float in [-size.x / 2 - 4, size.x / 2 + 4]:
		draw_rect(Rect2(x - 6, -64, 12, 64), wood.darkened(0.25))
	var w := size.x / 2
	if opened:
		draw_rect(Rect2(-w, -50, 14, 50), wood)
		draw_rect(Rect2(w - 14, -50, 14, 50), wood)
		return
	draw_rect(Rect2(-w, -50, size.x, 50), wood)
	for i in 6:
		draw_line(Vector2(-w + i * size.x / 6, -50), Vector2(-w + i * size.x / 6, 0), wood.darkened(0.45), 2.0)
	for y: float in [-40.0, -14.0]:
		draw_rect(Rect2(-w, y, size.x, 6), wood.darkened(0.3))
