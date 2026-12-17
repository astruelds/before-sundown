class_name PlayerLight
extends Node2D
## 빛 칸 (1-12c, docs/game_data.md "밤의 시야", player.json light_slot).
## 그림은 없다 (2026-12-15, player.json light_slot.visual "light_only"): 테오 둘레만 밝아진다 (디아블로식).
## 종류는 빛 모양으로 구별: light_color(색)와 flicker(일렁임 세기). 횃불 주황·크게 일렁, 등잔 노랑·조금, 등불 하양·거의 안.
## C(toggle_light)로 켜고 끈다.
## - 켜면 밤 시야가 컬러로 넓어진다 (횃불 5m, 광부의 등잔 6m, 등불 7m). 밤 시야 셰이더(NightVision)가 이 값을 읽는다.
## - 켠 빛은 망자를 부른다 (attracts_undead_m, 횃불 10m): 망자가 불빛 쪽(테오)으로 온다. 그룹 "light_lure".
## - 빛과 기름 (2026-12-16, light_slot.fuel):
##   횃불 = 소모품. 한 자루 20분(실제 시간) 타고 없어진다. 다 타면 가방의 다음 횃불로 저절로 (없으면 빛 칸이 빈다)
##   등잔류(등불 50분·반사 등잔 45분·광부의 등잔 70분) = 기름 게이지(0~100). 0이면 가방의 등잔 기름을 저절로 붓는다
##     (1초, 그동안 빛이 꺼짐, 빈 병 1개가 남음). 기름이 없으면 꺼지고 C를 눌러도 안 켜진다
##   20% 밑이면 빛이 일렁이며 약해진다. 부싯돌은 늘 있다: 켜는 데 1초, 소리 1m
##   시험용: F4로 빛 칸을 횃불 → 등불 → 광부의 등잔으로 바꿔 단다
## - 횃불 만들기 (materials.json torch.craft): 나뭇가지 1 + 천 1 + 등잔 기름 1 → 횃불 1, 2초, 빈 병이 남는다.
##   가방에서 언제든 (가방 화면은 2-4에서. 지금은 시험용 F6). 만드는 동안 움직이거나 맞으면 멈춘다
## 빛 칸 내용: GameState.equipment["light"] = {"id": "torch", "burn_left_s": 남은 초} 또는 {"id": "lantern", "fuel": 0~100}

const LURE_GROUP := "light_lure"

## 주황 빛 웅덩이 세기 (PointLight2D energy)
@export var glow_energy: float = 0.8
## 테오가 "기름이 다 돼 간다." 말풍선을 띄우는 남은 비율 (0이 되기 직전)
@export var bark_at: float = 0.05
## 빛이 달린 높이 (발밑에서 허리까지)
@export var glow_offset: Vector2 = Vector2(0, -24)

var lit: bool = false
var _glow: PointLight2D
var _time: float = 0.0
var _wobble: float = 0.0   # 지금 일렁임 (-1 ~ 1)
var _lighting_left: float = 0.0  # 부싯돌로 불붙이는 중 (초)
var _pour_left: float = 0.0      # 기름 붓는 중 (초)
var _warned_low: bool = false
var _barked: bool = false
var _craft_left: float = 0.0   # 횃불 만드는 중 (초)


func _ready() -> void:
	add_to_group(LURE_GROUP)
	var grad := Gradient.new()
	# 흰 둥근 빛 그림 + PointLight2D.color로 종류마다 색을 입힌다
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	_glow = PointLight2D.new()
	_glow.texture = tex
	_glow.position = glow_offset
	_glow.energy = glow_energy
	_glow.enabled = false
	add_child(_glow)


## 빛 칸에 달린 물건의 정보 (player.json light_slot.items.{id}). 비었으면 {}
func item() -> Dictionary:
	var id: String = GameState.equipment.get("light", {}).get("id", "")
	return GameData.player.get("light_slot", {}).get("items", {}).get(id, {})


func has_light() -> bool:
	return not item().is_empty()


## 지금 시야 반경 (미터). 꺼져 있거나 빛이 없으면 0 → 밤 시야는 빛 없음(3m 흑백)
func vision_radius_m() -> float:
	return float(item().get("radius_m", 0.0)) if lit else 0.0


func shows_color() -> bool:
	return lit and bool(item().get("color", true))


func toggle() -> void:
	if not has_light():
		print("빛 칸이 비었다")
		return
	if lit or _lighting_left > 0.0:
		_lighting_left = 0.0
		set_lit(false)
		return
	if fuel_ratio() <= 0.0 and not _try_pour():
		_out_of_oil()
		return
	# 부싯돌로 불붙이기: 1초, 작은 소리 (fuel.flint)
	var flint: Dictionary = _fuel_rules().get("flint", {})
	_lighting_left = float(flint.get("light_s", 1.0))
	NoiseBus.make_noise(global_position, float(flint.get("noise_m", 1.0)))
	print("부싯돌: 불붙이는 중")


func _fuel_rules() -> Dictionary:
	return GameData.player.get("light_slot", {}).get("fuel", {})


## 지금 빛의 기름 규칙 (fuel.per_item.{id})
func _fuel_item() -> Dictionary:
	return _fuel_rules().get("per_item", {}).get(str(GameState.equipment.get("light", {}).get("id", "")), {})


func _is_torch() -> bool:
	return bool(_fuel_item().get("consumable", false))


## 남은 기름(횃불은 남은 시간) 비율 0~1
func fuel_ratio() -> float:
	var slot: Dictionary = GameState.equipment.get("light", {})
	if slot.is_empty():
		return 0.0
	var fi := _fuel_item()
	if _is_torch():
		var full := float(fi.get("burn_min", 20)) * 60.0
		return clampf(float(slot.get("burn_left_s", full)) / full, 0.0, 1.0)
	var tank := float(fi.get("tank", 100))
	return clampf(float(slot.get("fuel", tank)) / tank, 0.0, 1.0)


## 기름 붓기 중인가 (그동안 빛이 꺼져 있다)
func is_pouring() -> bool:
	return _pour_left > 0.0


## 등잔에 가방의 기름 한 병을 붓기 시작 (1초). 기름이 없거나 횃불이면 false
func _try_pour() -> bool:
	if _is_torch() or not bool(_fuel_rules().get("auto_pour", true)):
		return false
	var oil := str(_fuel_rules().get("oil_item", "lamp_oil"))
	if not GameState.bag_take(oil):
		return false
	var bottle := str(_fuel_rules().get("bottle_returns", "empty_bottle"))
	if bottle != "":
		GameState.bag_add(bottle)
	_pour_left = 1.0
	print("기름을 붓는다 (남은 기름 %d병)" % GameState.bag_count(oil))
	return true


## 횃불 만들기 규칙 (materials.json torch.craft)
func _torch_craft() -> Dictionary:
	return GameData.get_material("torch").get("craft", {})


## 횃불 만들기 시작. 재료가 모자라면 무엇이 모자란지 알림
func start_craft_torch() -> bool:
	if _craft_left > 0.0:
		return false
	var c := _torch_craft()
	var short: PackedStringArray = []
	var needs: Dictionary = c.get("needs", {})
	for id: String in needs:
		var have := GameState.bag_count(id)
		if have < int(needs[id]):
			short.append("%s %d/%d" % [str(GameData.get_material(id).get("name_ko", id)), have, int(needs[id])])
	if not short.is_empty():
		Toast.say(get_tree(), tr("TOAST_CRAFT_NEED").replace("{list}", ", ".join(short)))
		return false
	_craft_left = float(c.get("seconds", 2.0))
	print("횃불 만드는 중...")
	return true


## 만드는 중인가 (0~1 진행, 아니면 -1). 화면 표시용
func craft_progress() -> float:
	if _craft_left <= 0.0:
		return -1.0
	return 1.0 - _craft_left / float(_torch_craft().get("seconds", 2.0))


func _craft_tick(delta: float) -> void:
	if _craft_left <= 0.0:
		return
	var p := get_parent() as CharacterBody2D
	if p and p.velocity.length() > 1.0:  # 움직이거나 맞아 밀리면 멈춘다
		_craft_left = 0.0
		Toast.say(get_tree(), tr("TOAST_CRAFT_STOPPED"))
		return
	_craft_left -= delta
	if _craft_left > 0.0:
		return
	_craft_left = 0.0
	var c := _torch_craft()
	var needs: Dictionary = c.get("needs", {})
	for id: String in needs:
		if GameState.bag_count(id) < int(needs[id]):  # 그 사이 재료가 줄었으면
			return
	for id: String in needs:
		GameState.bag_take(id, int(needs[id]))
	var oil := str(_fuel_rules().get("oil_item", "lamp_oil"))
	var bottle := str(_fuel_rules().get("bottle_returns", "empty_bottle"))
	if needs.has(oil) and bottle != "":
		GameState.bag_add(bottle, int(needs[oil]))  # 기름병은 빈 병으로 남는다
	var made := int(c.get("makes", 1))
	# 빛 칸이 비었으면 바로 단다, 아니면 가방으로
	if GameState.equipment.get("light", {}).is_empty():
		GameState.equipment["light"] = {"id": "torch"}
		made -= 1
	if made > 0:
		GameState.bag_add("torch", made)
	Toast.say(get_tree(), tr("TOAST_TORCH_MADE"))
	print("횃불을 만들었다 (가방 횃불 %d)" % GameState.bag_count("torch"))


## 시험용 F4: 빛 칸을 횃불 → 등불 → 광부의 등잔으로 바꿔 단다 (새것, 기름 가득)
func _debug_cycle() -> void:
	var order := ["torch", "lantern", "miner_lamp"]
	var id := str(GameState.equipment.get("light", {}).get("id", ""))
	var next: String = order[(order.find(id) + 1) % order.size()]
	var was_lit := lit
	set_lit(false)
	GameState.equipment["light"] = {"id": next}
	_warned_low = false
	_barked = false
	if was_lit:
		set_lit(true)
	print("시험: 빛 칸 = %s" % next)


func set_lit(on: bool) -> void:
	lit = on and has_light()
	_glow.enabled = lit
	if lit:
		_glow.color = Color.html(str(item().get("light_color", "#ffa040")))
		_apply_wobble()
	print("빛: ", "켬" if lit else "끔")


## 일렁임: 빠르기가 다른 sin 세 개를 더해 불규칙하게 (-1 ~ 1). 세기는 flicker (횃불 0.12 = ±12%)
func flicker() -> float:
	return float(item().get("flicker", 0.0))


## 밤 시야 반경에 곱할 값 (빛 세기보다 약하게, 1/4만 흔들린다)
func radius_wobble() -> float:
	return 1.0 + flicker() * 0.25 * _wobble if lit else 1.0


## 기름이 20% 밑이면 빛이 약해진다 (1 → 0.6)
func _low_mult() -> float:
	var warn := float(_fuel_rules().get("low_warn", 0.2))
	var r := fuel_ratio()
	return 1.0 if r >= warn else lerpf(0.6, 1.0, r / warn)


func _apply_wobble() -> void:
	var f := flicker()
	if fuel_ratio() < float(_fuel_rules().get("low_warn", 0.2)):
		f += 0.15  # 꺼져 가며 더 일렁인다
	_glow.energy = glow_energy * (1.0 + f * _wobble) * _low_mult()
	_glow.texture_scale = vision_radius_m() * NoiseBus.METER * 2.0 / 256.0 * (1.0 + f * 0.3 * _wobble)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_light"):
		toggle()
	if Input.is_action_just_pressed("debug_light_cycle"):
		_debug_cycle()
	if Input.is_action_just_pressed("debug_craft_torch"):
		start_craft_torch()
	_craft_tick(delta)
	if _lighting_left > 0.0:
		_lighting_left -= delta
		if _lighting_left <= 0.0:
			set_lit(true)
	if _pour_left > 0.0:
		_pour_left -= delta
		if _pour_left <= 0.0:
			GameState.equipment.get("light", {})["fuel"] = float(_fuel_item().get("tank", 100))
			_warned_low = false
			_barked = false
			set_lit(true)  # 다 부었으면 다시 켬
	if not lit:
		return
	_time += delta
	_wobble = (sin(_time * 11.0) * 0.5 + sin(_time * 17.3 + 1.3) * 0.3 + sin(_time * 5.1 + 2.1) * 0.2)
	_apply_wobble()
	_burn(delta)


## 켜 둔 동안 탄다 (실제 시간. 게임이 멈추면 이 노드도 멈춰서 안 탄다)
func _burn(delta: float) -> void:
	var slot: Dictionary = GameState.equipment.get("light", {})
	var fi := _fuel_item()
	if _is_torch():
		var full := float(fi.get("burn_min", 20)) * 60.0
		slot["burn_left_s"] = float(slot.get("burn_left_s", full)) - delta
	else:
		var tank := float(fi.get("tank", 100))
		slot["fuel"] = float(slot.get("fuel", tank)) - float(fi.get("per_min", 2.0)) / 60.0 * delta
	var r := fuel_ratio()
	if r < float(_fuel_rules().get("low_warn", 0.2)) and not _warned_low:
		_warned_low = true  # 게이지 깜빡임·빛 약해짐은 HudLight·_apply_wobble이 비율을 보고 한다
	if r < bark_at and not _barked:
		_barked = true
		var p := get_parent() as Node2D
		if p:
			SpeechBubble.say(p, "bark_light_low")  # "기름이 다 돼 간다."
	if r > 0.0:
		return
	var id := str(slot.get("id", ""))
	if _is_torch():
		# 다 탄 횃불은 없어지고, 가방의 다음 횃불로 저절로
		if GameState.bag_take(id):
			GameState.equipment["light"] = {"id": id}
			_warned_low = false
			_barked = false
			print("횃불이 다 탔다 → 다음 횃불 (남은 %d자루)" % GameState.bag_count(id))
		else:
			set_lit(false)
			GameState.equipment["light"] = {}
			Toast.say(get_tree(), tr("TOAST_TORCH_BURNT_OUT"))
			print("횃불이 다 탔다. 남은 횃불이 없다")
		return
	set_lit(false)
	if not _try_pour():
		_out_of_oil()


func _out_of_oil() -> void:
	Toast.say(get_tree(), tr("TOAST_OUT_OF_OIL"))
	print("기름이 떨어졌다")


# ---------------------------------------------------------------- 망자를 부르는 불빛 (light_lure)

func is_lit() -> bool:
	return lit


func lure_radius_px() -> float:
	return float(item().get("attracts_undead_m", 0.0)) * NoiseBus.METER


## 걸어서 모이는 거리 (light_seen_by_los.max_m: 횃불 40m·등불 28m·광부의 등잔 18m). 시야선이 이어질 때만
func lure_max_px() -> float:
	var id: String = GameState.equipment.get("light", {}).get("id", "")
	var m: Variant = GameData.player.get("light_slot", {}).get("light_seen_by_los", {}).get("max_m", {}).get(id, 0)
	return (float(m) if m is float or m is int else 0.0) * NoiseBus.METER


## 빛 둘레 (시야선 검사용)
func vision_radius_px() -> float:
	return vision_radius_m() * NoiseBus.METER


## 망자가 오는 곳 = 테오 (빛이 따라 움직인다)
func lure_point() -> Vector2:
	return global_position


## 불 둘레를 서성이지 않고 바로 온다
func lure_pace_m() -> float:
	return 0.5
