@tool
class_name Grave
extends Interactable
## 무덤 (1-13). 옆에서 G → 삽질을 시작해 dig_s초 동안 판다. docs/game_data.md 8절, data/loot.json graves.
##   - 삽질할 때마다 소리가 난다 (player.json noise_m.dig: 낮 4m · 밤 8m) → 밤에 파면 망자가 몰려온다
##   - 움직이거나 공격·막기·구르기를 누르면, 또는 맞으면 멈춘다. 판 만큼은 남아서 다시 G로 이어 판다
##   - 다 파면 털린 무덤이 된다 (GameState.looted_graves에 grave_id). 털린 무덤은 다시 털 수 없다
##   - 나오는 것: loot.json graves[grave_type] (지금은 은화만. 2단계에서 땅에 떨어지는 동전으로 바꾼다)

## 무덤마다 다른 이름 (저장에 쓰인다). 맵마다 겹치지 않게
@export var grave_id: String = "test_grave_1"
## loot.json graves의 종류 (recent 최근 망자 / old 오래된 망자 / monk 수도사 …)
@export var grave_type: String = "old"
## 다 파는 데 걸리는 시간 (초)
@export var dig_s: float = 3.0
## 삽질 한 번 간격 (초): 이때마다 소리
@export var stroke_s: float = 0.75
## 그림 (임시 네모): 둔덕 폭·높이
@export var mound_size: Vector2 = Vector2(40, 16):
	set(v):
		mound_size = v
		queue_redraw()

var dug: float = 0.0          # 판 시간
var _digger: Player = null    # 지금 파는 사람 (없으면 null)
var _stroke_left: float = 0.0


func _init() -> void:
	kind = "grave"
	label_key = "PROMPT_DIG"
	prompt_offset = Vector2(0, -64)


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	# 바닥 띠: 둔덕은 지나갈 수 없다 (1번 층 world = 예전 무덤 소품과 같음)
	var body := StaticBody2D.new()
	body.name = "Foot"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(mound_size.x - 4, 12)
	shape.shape = rect
	shape.position = Vector2(0, -6)
	body.add_child(shape)
	add_child(body)
	if is_looted():
		enabled = false
		dug = dig_s


## 전역 스크립트(Autoload)는 이름 대신 /root 경로로 부른다: 시험 맵 만드는 도구(에디터 밖 스크립트)에서도 이 파일이 읽히게
func _auto(n: String) -> Node:
	return get_node("/root/" + n)


func is_looted() -> bool:
	return grave_id in _auto("GameState").looted_graves


func is_digging() -> bool:
	return _digger != null


func _on_interact(player: Player) -> void:
	if is_looted() or is_digging() or player.pose != "":
		return
	_digger = player
	_stroke_left = 0.0  # 첫 삽은 바로
	enabled = false     # 파는 동안은 [G] 안내를 숨긴다 (대신 진행 막대)
	player.pose = "dig"
	player.queue_redraw()
	print("무덤 파기 시작: %s (%.1f / %.1f초)" % [grave_id, dug, dig_s])


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _digger == null:
		return
	if _should_stop(_digger):
		_stop(false)
		return
	_stroke_left -= delta
	if _stroke_left <= 0.0:
		_stroke_left = stroke_s
		var noise: Dictionary = _auto("GameData").player.get("noise_m", {}).get("dig", {})
		_auto("NoiseBus").make_noise(global_position, float(noise.get("night" if _auto("TimeManager").is_night() else "day", 4.0)))
	dug += delta
	queue_redraw()
	if dug >= dig_s:
		_stop(true)


## 그만 팔 때: 이동·공격·막기·구르기 키, 맞거나 쓰러짐
func _should_stop(p: Player) -> bool:
	if Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO:
		return true
	for a in ["attack", "block", "parry", "dodge"]:
		if InputMap.has_action(a) and Input.is_action_just_pressed(a):
			return true
	return p.health != null and (p.health.is_down() or p.health.is_pushed())


func _stop(finished: bool) -> void:
	var p := _digger
	_digger = null
	if p.pose == "dig":
		p.pose = ""
		p.queue_redraw()
	if finished:
		_loot()
	else:
		enabled = true
		print("무덤 파기 멈춤: %.1f / %.1f초" % [dug, dig_s])
	queue_redraw()


## 다 팠다: 털린 무덤으로 적고 은화를 얻는다
func _loot() -> void:
	_auto("GameState").looted_graves.append(grave_id)
	enabled = false
	var table: Dictionary = _auto("GameData").loot.get("graves", {}).get(grave_type, {})
	var span: Array = table.get("silver", [0, 0])
	var silver := randi_range(int(span[0]), int(span[1])) if span.size() >= 2 else 0
	_auto("GameState").add_money(silver * int(_auto("GameData").currency.get("copper_per_silver", 10)))
	print("무덤을 다 팠다: %s — 은화 %d (지금 은화 %d 동화 %d)" % [grave_id, silver, _auto("GameState").get_silver(), _auto("GameState").get_copper_rest()])


func _draw() -> void:
	var w := mound_size.x
	var h := mound_size.y
	var looted := dug >= dig_s and not Engine.is_editor_hint()
	if looted:
		# 털린 무덤 (임시): 파낸 구덩이 + 옆에 흙더미, 비석은 그대로
		draw_rect(Rect2(-w / 2, -h, w, h), Color(0.12, 0.09, 0.07))
		draw_rect(Rect2(w / 2 - 2, -h * 0.7, 14, h * 0.7), Color(0.42, 0.32, 0.22))
	else:
		draw_rect(Rect2(-w / 2, -h, w, h), Color(0.35, 0.28, 0.22))  # 흙 둔덕
	draw_rect(Rect2(-8, -h - 24, 16, 30), Color(0.6, 0.6, 0.62))      # 비석
	draw_rect(Rect2(-8, -h - 24, 16, 4), Color(0.72, 0.72, 0.74))
	if dug > 0.0 and dug < dig_s:
		# 진행 막대: 비석 위
		var bw := 40.0
		var at := Vector2(-bw / 2, -h - 36)
		draw_rect(Rect2(at, Vector2(bw, 5)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(at, Vector2(bw * dug / dig_s, 5)), Color(0.85, 0.7, 0.4))
