class_name NightCampFire
extends FieldFire
## 야영 모닥불 (7장~ 노숙, player.json camp). 십자가가 없는 곳이라 망자·짐승이 올 수 있다.
##   - 처음 피울 때 장작 firewood_needed(10)개가 있어야 한다. start_logs만큼 넣고 불이 붙는다
##   - 장작 하나가 log_burn_s초 탄다 (최대 max_logs). 꺼지기 전에 G → 장작 넣기. 꺼지면 장작 1개로 다시 피운다
##   - 불 firewood_key.range_m(3m) 안에서 R(add_firewood) = 메뉴 없이 장작 1개 바로 넣기 (2026-12-26)
##   - 불 크기는 바뀌지 않는다. 얼마 안 남으면 머리 위 장작 표시가 붉게 깜빡인다
##   - G 메뉴: 장작 넣기 · 요리하기(날고기 1 → 구운 고기 10) · 야영 식사(일행 수만큼) · 불 끄기
##   - 밤에 자는 동료(CampSleeper)가 있으면, 가까이서 배회하는 적이 그쪽으로 다가온다 (늦으면 자는 사람을 먼저 친다)

## 야영하는 일행 수 (야영 식사에 쓰는 구운 고기 수). 7장 = 테오·브람·핍·사냥꾼 둘
@export var party: int = 5
## 자는 사람 냄새를 맡고 다가오는 거리 (미터)
@export var sleeper_lure_m: float = 14.0

var burn_left_s: float = 0.0
var _ever_lit: bool = false
var _ate_day: int = -1
var _cook_left: float = 0.0
var _cook_total: float = 1.0
var _cook: Player = null
var _lure_check_s: float = 0.0


func _ready() -> void:
	super._ready()
	OverHead.attach(self, _draw_over)


func _camp() -> Dictionary:
	return GameData.player.get("camp", {})


func _fire_rule() -> Dictionary:
	return _camp().get("fire", {})


func _recipe() -> Dictionary:
	return GameData.hunting.get("camp_cooking", {})


func _log_s() -> float:
	return float(_fire_rule().get("log_burn_s", 45.0))


func _max_s() -> float:
	return _log_s() * float(_fire_rule().get("max_logs", 6))


func _apply() -> void:
	super._apply()
	label_key = "PROMPT_CAMPFIRE" if lit else "PROMPT_FIRE_LIGHT"


func _on_interact(player: Player) -> void:
	if _cook:
		return
	if not lit:
		_try_light()
		return
	var menu := CampMenu.find(get_tree())
	if menu == null:
		return
	var logs := GameState.bag_count("firewood")
	var raw := str(_recipe().get("from", "food_raw_meat"))
	var roast := str(_recipe().get("to", "food_roast_meat"))
	var meal := party * int(_recipe().get("camp_meal", {}).get("per_person", 1))
	var items: Array[Dictionary] = [
		{"id": "feed", "text": tr("CAMP_FEED").replace("{n}", str(logs)), "on": logs > 0 and burn_left_s + _log_s() <= _max_s() + 1.0},
		{"id": "cook", "text": tr("CAMP_COOK").replace("{n}", str(GameState.bag_count(raw))), "on": GameState.bag_count(raw) > 0},
		{"id": "meal", "text": tr("CAMP_MEAL").replace("{n}", str(meal)), "on": GameState.bag_count(roast) >= meal and _ate_day != GameState.day},
		{"id": "out", "text": tr("PROMPT_FIRE_PUT_OUT"), "on": true},
	]
	menu.open_items(items, _on_menu.bind(player, meal))


func _on_menu(id: String, player: Player, meal: int) -> void:
	match id:
		"feed":
			feed()
		"cook":
			_start_cook(player)
		"meal":
			_eat_together(meal)
		"out":
			set_lit(false)


## 불 피우기: 처음엔 장작 10개를 모아 와야 하고, 꺼진 불은 1개면 다시 붙는다
func _try_light() -> void:
	var need := 1 if _ever_lit else int(_camp().get("firewood_needed", 10))
	var use := 1 if _ever_lit else int(_fire_rule().get("start_logs", 2))
	if burn_left_s <= 0.0:
		if GameState.bag_count("firewood") < need:
			Toast.say(get_tree(), tr("TOAST_NEED_FIREWOOD").replace("{n}", str(GameState.bag_count("firewood"))).replace("{m}", str(need)))
			return
		GameState.bag_take("firewood", use)
		burn_left_s = _log_s() * use
	_ever_lit = true
	set_lit(true)


func feed() -> void:
	if GameState.bag_take("firewood", 1):
		burn_left_s = minf(_max_s(), burn_left_s + _log_s())
		print("장작 넣음: %.0f초 남음, 가방 장작 %d" % [burn_left_s, GameState.bag_count("firewood")])


func _key_rule() -> Dictionary:
	return _camp().get("firewood_key", {})


## 이 자리에서 R은 장작 넣기인가 (불 3m 안). 그러면 기술 칸 3번은 나가지 않는다 (PlayerSkills)
static func takes_firewood_key(tree: SceneTree, at: Vector2) -> bool:
	for n in tree.get_nodes_in_group(LURE_GROUP):
		var f := n as NightCampFire
		if f and at.distance_to(f.global_position) <= float(f._key_rule().get("range_m", 3.0)) * NoiseBus.METER:
			return true
	return false


## R을 눌렀다: 가장 가까운 야영 모닥불 하나만 답한다. 멀어도 불이 보이는 거리(hint_m)면 머리 위에 짧은 안내
func _firewood_key() -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.pose != "" or _cook or (p.health and p.health.is_down()):
		return
	var d := p.global_position.distance_to(global_position)
	for n in get_tree().get_nodes_in_group(LURE_GROUP):
		if n is NightCampFire and n != self and p.global_position.distance_to((n as Node2D).global_position) < d:
			return
	if d > float(_key_rule().get("hint_m", 12.0)) * NoiseBus.METER:
		return  # 불과 상관없는 곳: R은 기술 칸 3번의 키
	if d > float(_key_rule().get("range_m", 3.0)) * NoiseBus.METER:
		SpeechBubble.say(p, "bark_fire_far")
	elif GameState.bag_count("firewood") <= 0:
		SpeechBubble.say(p, "bark_no_firewood")
	elif not lit:
		_try_light()
	elif burn_left_s + _log_s() > _max_s() + 1.0:
		SpeechBubble.say(p, "bark_fire_full")
	else:
		feed()


## R로 넣을 수 있는 거리 안에 테오가 있나 (안내를 띄울 때)
func _player_near() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Player
	return p != null and p.global_position.distance_to(global_position) <= float(_key_rule().get("range_m", 3.0)) * NoiseBus.METER


func _start_cook(player: Player) -> void:
	_cook = player
	_cook_total = float(_recipe().get("cook_s", 2.0))
	_cook_left = _cook_total
	player.pose = "cook"
	player.queue_redraw()


func _stop_cook() -> void:
	_cook.pose = ""
	_cook.queue_redraw()
	_cook = null


## 일행이 함께 먹는다: 구운 고기 n개가 줄고 테오는 하나만큼 배가 부르다. 하룻밤에 한 번
## 미정(TODO): 발리 몫, 고기가 모자랄 때의 불이익 (hunting.json camp_cooking.todo_ko)
func _eat_together(n: int) -> void:
	if not GameState.bag_take(str(_recipe().get("to", "food_roast_meat")), n):
		return
	_ate_day = GameState.day
	var food: Dictionary = GameData.foods.get(str(_recipe().get("to", "food_roast_meat")), {})
	GameState.hunger = minf(100.0, GameState.hunger + float(food.get("fullness", 0)))
	Toast.say(get_tree(), tr("TOAST_CAMP_MEAL").replace("{n}", str(n)))


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("add_firewood"):
		_firewood_key()
	if lit:
		burn_left_s = maxf(0.0, burn_left_s - delta)
		if burn_left_s <= 0.0:
			set_lit(false)
			Toast.say(get_tree(), tr("TOAST_FIRE_OUT"))
			print("모닥불이 꺼졌다")
	if _cook:
		if Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO or not lit \
				or (_cook.health and (_cook.health.is_down() or _cook.health.is_pushed())):
			_stop_cook()  # 움직이거나 맞으면 그만둔다 (날고기는 그대로)
		else:
			_cook_left -= delta
			if _cook_left <= 0.0:
				_stop_cook()
				if GameState.bag_take(str(_recipe().get("from", "food_raw_meat")), int(_recipe().get("from_count", 1))):
					var n := int(_recipe().get("to_count", 10))
					GameState.bag_add(str(_recipe().get("to", "food_roast_meat")), n)
					Toast.say(get_tree(), "%s +%d" % [GameData.item_name(str(_recipe().get("to", ""))), n])
					print("요리: 구운 고기 +%d" % n)
	_lure_check_s -= delta
	if _lure_check_s <= 0.0 and GameState.is_night:
		_lure_check_s = 1.0
		_lure_to_sleepers()


## 배회하는 적이 가장 가까운 자는 사람 쪽으로 다가온다. 불을 무서워하는 짐승은 불이 꺼졌을 때만 온다 (불빛이 막는다)
func _lure_to_sleepers() -> void:
	for n in get_tree().get_nodes_in_group("targetable"):
		var u := n as Undead
		if u == null or u.ai != Undead.AI.WANDER or u.is_dead():
			continue
		var s := CampSleeper.nearest_asleep(get_tree(), u.global_position)
		if s and u.global_position.distance_to(s.global_position) <= sleeper_lure_m * NoiseBus.METER:
			u.hear(s.global_position, 3.0)


## 불 위 표시: 남은 장작, [R] 안내, 굽기 막대 (맨 위 층)
func _draw_over(c: CanvasItem) -> void:
	if lit:
		# 남은 장작: 머리 위 작은 장작 칸 (꺼지기 전에 붉게 깜빡)
		var n := int(_fire_rule().get("max_logs", 6))
		var low := burn_left_s <= _max_s() * float(_fire_rule().get("low_ratio", 0.25))
		for i in n:
			var k := clampf(burn_left_s / _log_s() - i, 0.0, 1.0)
			var r := Rect2(-n * 5.0 + i * 10.0, -60, 8, 5)
			c.draw_rect(r, Color(0, 0, 0, 0.55))
			var col := Color(0.85, 0.6, 0.3)
			if low and sin(_time * 10.0) > 0.0:
				col = Color(1.0, 0.3, 0.2)
			c.draw_rect(Rect2(r.position, Vector2(8 * k, 5)), col)
	if lit and not _cook and _player_near() and GameState.bag_count("firewood") > 0:
		PlayerInteract.draw_prompt(c, "add_firewood", tr("PROMPT_ADD_FIREWOOD"), Vector2(0, -98), 16)
	if _cook:
		c.draw_rect(Rect2(-24, -92, 48, 6), Color(0, 0, 0, 0.6))
		c.draw_rect(Rect2(-24, -92, 48 * (1.0 - _cook_left / _cook_total), 6), Color(0.95, 0.75, 0.4))
