class_name BaliScout
extends Node2D
## 길을 알려 주는 발리 (8장 옥수수밭, 임시 색 네모). 언어가 아니라 몸짓으로만 알린다 (quests.json M08 cornfield_ko):
##   안전 = 꼬리를 흔들며 앞장선다 / 근처(near_m) = 귀를 세우고 그쪽으로 코를 킁킁 / 바로 앞(close_m) = 몸을 낮추고 으르렁
## 발리는 짖지 않고 싸우지도 맞지도 않는다. 옥수수보다 위에 그려 늘 보인다.

enum Sign { SAFE, NEAR, CLOSE }

## 지나갈 길 (맵 좌표). 발리는 다음 자리 쪽으로 앞장선다
@export var route: PackedVector2Array = PackedVector2Array()
@export var near_m: float = 8.0
@export var close_m: float = 3.5
@export var speed_mps: float = 5.0

var now: Sign = Sign.SAFE:
	set(v): now = v; queue_redraw()
## 이를 드러냈나 (1장 물리는 장면)
var teeth: bool = false:
	set(v): teeth = v; queue_redraw()
var _step: int = 0
var _nose: Vector2 = Vector2.RIGHT
var _said_s: float = 0.0
var _time: float = 0.0
var _fetch := BaliFetch.new()   # 둘레 4m의 동전 줍기


func _ready() -> void:
	z_index = 4
	add_child(_fetch)


func _physics_process(delta: float) -> void:
	_time += delta
	_said_s -= delta
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	while _step < route.size() - 1 and p.global_position.distance_to(route[_step]) < 3.0 * NoiseBus.METER:
		_step += 1
	var nearest: Undead = null
	var best := near_m * NoiseBus.METER
	for n in get_tree().get_nodes_in_group("targetable"):
		var u := n as Undead
		if u and not u.is_dead() and u.global_position.distance_to(p.global_position) < best:
			best = u.global_position.distance_to(p.global_position)
			nearest = u
	var was := now
	now = Sign.SAFE if nearest == null else (Sign.CLOSE if best <= close_m * NoiseBus.METER else Sign.NEAR)
	var ahead := (route[_step] - p.global_position).normalized() if _step < route.size() else Vector2.RIGHT
	_nose = (nearest.global_position - global_position).normalized() if nearest else ahead
	if now != was and _said_s <= 0.0 and now != Sign.SAFE:
		_said_s = 2.5
		SpeechBubble.say(self, "bark_bali_growl" if now == Sign.CLOSE else "bark_bali_sniff")
	# 안전하면 두 걸음 앞, 아니면 테오 곁
	var goal := p.global_position + ahead * (62.0 if now == Sign.SAFE else 34.0)
	var d := goal - global_position
	if d.length() > 8.0:
		global_position += d.normalized() * minf(d.length(), speed_mps * NoiseBus.METER * delta)
	queue_redraw()


## 그쪽을 본다 (장면에서 쓴다)
func look(dir: Vector2) -> void:
	_nose = dir.normalized()
	queue_redraw()


func _draw() -> void:
	var fur := Color(0.86, 0.78, 0.62)
	var line := Color(0.2, 0.14, 0.09)
	draw_set_transform(_fetch.lift())  # 동전을 받으면 깡충
	var face := 1.0 if _nose.x >= 0.0 else -1.0
	var low := 6.0 if now == Sign.CLOSE else 0.0
	draw_rect(Rect2(-14, -20 + low, 28, 12), fur)
	draw_rect(Rect2(-14, -20 + low, 28, 12), line, false, 1.0)
	for x: float in [-11.0, 7.0]:
		draw_rect(Rect2(x, -8 + low, 4, 8 - low), fur.darkened(0.2))
	var head := Vector2(face * 16, -24 + low * 1.4)
	draw_circle(head, 7, fur)
	draw_circle(head + _nose * 8.0, 2.5, line)  # 코: 망자가 있는 쪽을 가리킨다
	if teeth:  # 주둥이 아래로 드러난 이빨
		draw_rect(Rect2(head + Vector2(face * 6 - 5, 2), Vector2(10, 3)), Color(0.35, 0.08, 0.08))
		for i in 3:
			draw_rect(Rect2(head + Vector2(face * 6 - 4 + i * 3, 2), Vector2(2, 3)), Color.WHITE)
	if now != Sign.SAFE:
		for s: float in [-3.0, 3.0]:
			draw_line(head + Vector2(s, -5), head + Vector2(s, -12), fur.darkened(0.2), 3.0)  # 세운 귀
	var wag := sin(_time * 16.0) * 7.0 if now == Sign.SAFE else 0.0
	draw_line(Vector2(-face * 14, -18 + low), Vector2(-face * 21 + wag, -28 + low), fur, 3.0)
	if now != Sign.SAFE and not teeth:
		# 코끝에서 그쪽으로 뻗는 냄새 줄기
		var col := Color(1.0, 0.45, 0.35, 0.9) if now == Sign.CLOSE else Color(1.0, 0.9, 0.6, 0.8)
		for i in 3:
			var k := fmod(_time * 1.5 + i / 3.0, 1.0)
			draw_circle(head + _nose * (14.0 + k * 26.0), 2.5, Color(col, col.a * (1.0 - k)))
