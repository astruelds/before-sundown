@tool
class_name Cache
extends Interactable
## 버려진 짐 (1-13, 2026-12-15 무덤 파기를 없애고 바꿈). 사람들이 망자를 피해 급히 떠나며 남긴 궤짝·보따리·보급 마차.
## docs/game_data.md 8절, data/loot.json caches.
##   - 옆에서 G → 2초 동안 연다. 뒤적이는 동안 소리가 난다 (player.json noise_m.dig: 낮 4m · 밤 8m)
##   - 움직이거나 공격·막기·구르기를 누르면, 또는 맞으면 멈추고 진행이 처음으로 (loot.json caches.open_rule)
##   - 다 열면 열린 모양이 되고 다시 못 연다 (GameState.opened_caches에 cache_id)
##   - 나오는 것: loot.json caches[cache_type] (지금은 동전만, 땅에 떨어져 지나가면 주움. 물건은 가방을 만들 때)
## 땅에 묻힌 보따리(buried_bundle, 발리가 찾음, 파내기)는 따로 만든다 (그때 테오 dig 동작을 쓴다).

enum Look { CHEST, BUNDLE, WAGON }

## 짐마다 다른 이름 (저장에 쓰인다). 맵마다 겹치지 않게
@export var cache_id: String = "test_cache_1"
## loot.json caches의 종류 (abandoned_home 버려진 집 궤짝 / refugee_bundle 피난민 보따리 / supply_wagon 군 보급 마차 …)
@export var cache_type: String = "abandoned_home"
## 그림 (임시 네모)
@export var look: Look = Look.CHEST:
	set(v):
		look = v
		queue_redraw()
## 다 여는 데 걸리는 시간 (초)
@export var open_s: float = 2.0
## 뒤적이는 소리 간격 (초)
@export var rustle_s: float = 0.5

var opened: float = 0.0       # 연 시간
var _opener: Player = null    # 지금 여는 사람 (없으면 null)
var _rustle_left: float = 0.0


func _init() -> void:
	kind = "cache"
	label_key = "PROMPT_OPEN"
	prompt_offset = Vector2(0, -64)


## 전역 스크립트(Autoload)는 이름 대신 /root 경로로 부른다: 시험 맵 만드는 도구(에디터 밖 스크립트)에서도 이 파일이 읽히게
func _auto(n: String) -> Node:
	return get_node("/root/" + n)


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	OverHead.attach(self, _draw_bar)
	if look != Look.BUNDLE:
		# 궤짝·마차는 지나갈 수 없고, 앉으면 뒤에 숨을 수 있는 낮은 물건 (6번 층 props)
		var body := StaticBody2D.new()
		body.name = "Foot"
		body.collision_layer = 32
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(44, 14) if look == Look.CHEST else Vector2(76, 18)
		shape.shape = rect
		shape.position = Vector2(0, -rect.size.y / 2)
		body.add_child(shape)
		add_child(body)
	if is_opened():
		enabled = false
		opened = open_s


func is_opened() -> bool:
	return cache_id in _auto("GameState").opened_caches


func is_opening() -> bool:
	return _opener != null


func _on_interact(player: Player) -> void:
	if is_opened() or is_opening() or player.pose != "":
		return
	_opener = player
	_rustle_left = 0.0  # 첫 소리는 바로
	enabled = false     # 여는 동안은 [G] 안내를 숨긴다 (대신 진행 막대)
	player.pose = "open"
	player.queue_redraw()
	print("짐 열기 시작: %s (%.1f / %.1f초)" % [cache_id, opened, open_s])


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _opener == null:
		return
	if _should_stop(_opener):
		_stop(false)
		return
	_rustle_left -= delta
	if _rustle_left <= 0.0:
		_rustle_left = rustle_s
		var noise: Dictionary = _auto("GameData").player.get("noise_m", {}).get("dig", {})
		_auto("NoiseBus").make_noise(global_position, float(noise.get("night" if _auto("TimeManager").is_night() else "day", 4.0)))
	opened += delta
	queue_redraw()
	if opened >= open_s:
		_stop(true)


## 그만 열 때: 이동·공격·막기·구르기 키, 맞거나 쓰러짐
func _should_stop(p: Player) -> bool:
	if Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO:
		return true
	for a in ["attack", "block", "parry", "dodge"]:
		if InputMap.has_action(a) and Input.is_action_just_pressed(a):
			return true
	return p.health != null and (p.health.is_down() or p.health.is_pushed())


func _stop(finished: bool) -> void:
	var p := _opener
	_opener = null
	if p.pose == "open":
		p.pose = ""
		p.queue_redraw()
	if finished:
		_loot()
	else:
		enabled = true
		# 멈추면 진행이 처음(0)으로 (loot.json caches.open_rule.keep_progress = false, 2026-12-16)
		var rule: Dictionary = _auto("GameData").loot.get("caches", {}).get("open_rule", {})
		if not bool(rule.get("keep_progress", false)):
			opened = 0.0
		print("짐 열기 멈춤: 진행 %.1f / %.1f초" % [opened, open_s])
	queue_redraw()


## 다 열었다: 연 짐으로 적고 동전을 얻는다 (동화 범위 + 은화 범위 또는 은화 확률 1개)
func _loot() -> void:
	var gs := _auto("GameState")
	gs.opened_caches.append(cache_id)
	enabled = false
	var table: Dictionary = _auto("GameData").loot.get("caches", {}).get(cache_type, {})
	var copper := _roll(table.get("copper", []))
	var silver := _roll(table.get("silver", []))
	if silver == 0 and randf() < float(table.get("silver_chance", 0.0)):
		silver = 1
	_drop_coins(true, silver)
	_drop_coins(false, copper)
	print("짐을 열었다: %s — 은화 %d, 동화 %d (땅에 떨어짐)" % [cache_id, silver, copper])


## 동전을 짐 앞 땅에 톡 튀어나오게 떨어뜨린다 (테오가 지나가면 저절로 주움, CoinPickup)
## CoinPickup은 이름(class_name) 대신 파일로 불러온다: 시험 맵 만드는 도구에서도 이 파일이 읽히게
func _drop_coins(is_silver: bool, n: int) -> void:
	if n <= 0:
		return
	var coin: Node2D = load("res://scripts/props/coin_pickup.gd").new()
	coin.set("silver", is_silver)
	coin.set("count", n)
	get_parent().add_child(coin)
	coin.global_position = global_position + Vector2(-14.0 if is_silver else 14.0, 22)
	coin.call("pop_from", global_position + Vector2(0, -10))

## [최소, 최대] 사이 정수 하나 (없으면 0)
func _roll(span: Array) -> int:
	return randi_range(int(span[0]), int(span[1])) if span.size() >= 2 else 0


func _draw() -> void:
	var done := opened >= open_s and not Engine.is_editor_hint()
	match look:
		Look.CHEST:  # 궤짝: 나무 상자 + 뚜껑. 열리면 뚜껑이 뒤로 젖혀지고 속이 어둡다
			draw_rect(Rect2(-22, -26, 44, 26), Color(0.48, 0.32, 0.18))
			draw_rect(Rect2(-22, -14, 44, 3), Color(0.32, 0.22, 0.12))
			if done:
				draw_rect(Rect2(-20, -26, 40, 8), Color(0.1, 0.07, 0.05))
				draw_rect(Rect2(-22, -40, 44, 14), Color(0.56, 0.38, 0.22))
			else:
				draw_rect(Rect2(-23, -32, 46, 8), Color(0.56, 0.38, 0.22))
				draw_rect(Rect2(-3, -26, 6, 6), Color(0.75, 0.65, 0.3))  # 걸쇠
		Look.BUNDLE:  # 보따리: 천 꾸러미 + 매듭. 열리면 펼쳐진 천
			if done:
				draw_colored_polygon(PackedVector2Array([Vector2(-22, 0), Vector2(-14, -14), Vector2(14, -14), Vector2(22, 0)]), Color(0.62, 0.55, 0.42))
			else:
				draw_circle(Vector2(0, -12), 14, Color(0.62, 0.55, 0.42))
				draw_rect(Rect2(-4, -30, 8, 8), Color(0.5, 0.42, 0.3))  # 매듭
		Look.WAGON:  # 쓰러진 보급 마차: 짐칸 + 바퀴. 열리면 덮개가 걷혀 짐칸 속이 보인다
			draw_rect(Rect2(-38, -30, 76, 24), Color(0.42, 0.3, 0.18))
			draw_circle(Vector2(-26, -6), 10, Color(0.3, 0.22, 0.14))
			draw_circle(Vector2(26, -6), 10, Color(0.3, 0.22, 0.14))
			if done:
				draw_rect(Rect2(-34, -30, 68, 8), Color(0.1, 0.07, 0.05))
			else:
				draw_rect(Rect2(-40, -40, 80, 14), Color(0.72, 0.68, 0.56))  # 천 덮개


## 여는 진행 막대: 짐 남쪽에 선 테오에게 가리지 않게 맨 위 층(OverHead)에 그린다
func _draw_bar(c: CanvasItem) -> void:
	if opened > 0.0 and opened < open_s:
		var bw := 40.0
		var at := Vector2(-bw / 2, -50)
		c.draw_rect(Rect2(at, Vector2(bw, 5)), Color(0, 0, 0, 0.6))
		c.draw_rect(Rect2(at, Vector2(bw * opened / open_s, 5)), Color(0.85, 0.7, 0.4))
