class_name PlayerLight
extends Node2D
## 빛 칸 (1-12c, docs/game_data.md "밤의 시야", player.json light_slot).
## 그림은 없다 (2026-12-15, player.json light_slot.visual "light_only"): 테오 둘레만 밝아진다 (디아블로식).
## 종류는 빛 모양으로 구별: light_color(색)와 flicker(일렁임 세기). 횃불 주황·크게 일렁, 등잔 노랑·조금, 등불 하양·거의 안.
## C(toggle_light)로 켜고 끈다.
## - 켜면 밤 시야가 컬러로 넓어진다 (횃불 11m, 광부의 등잔 12m, 등불 13m). 밤 시야 셰이더(NightVision)가 이 값을 읽는다.
## - 켠 빛은 망자를 부른다 (2026-12-17 light_seen_by_los.by_light): 횃불은 맵 전체(가로막히지 않으면 모두),
##   등불·광부의 등잔은 테오를 정면으로 보는 망자만, 반사 등잔은 빛줄기 안 + 정면만. 그룹 "light_lure".
## - 빛과 기름 (2026-12-16, light_slot.fuel):
##   시간은 모두 실제 플레이 시간 (게임 속 시계 분이 아니다. 밤 하나 = 실제 30분)
##   횃불 = 기름 없는 일회용. 한 자루 20분 타고 없어진다. 다 타면 가방의 다음 횃불로 저절로 (없으면 빛 칸이 빈다)
##   등잔류(등불 50분·반사 등잔 45분·광부의 등잔 70분) = 기름 게이지(0~100). 0이면 가방의 등잔 기름을 저절로 붓는다
##     (1초, 그동안 빛이 꺼짐, 빈 병 1개가 남음). 기름이 없으면 꺼지고 C를 눌러도 안 켜진다
##   20% 밑이면 빛이 일렁이며 약해진다. 부싯돌은 늘 있다: 켜는 데 1초, 소리 1m
##   시험용: F4로 빛 칸을 횃불 → 등불 → 광부의 등잔으로 바꿔 단다
## - 횃불 만들기 (materials.json torch.craft, 2026-12-17): 나뭇가지 1 + 천 1 → 횃불 1, 2초. 기름은 쓰지 않는다 (등잔류에만).
##   가방에서 언제든 (가방 화면은 2-4에서. 지금은 시험용 F6). 만드는 동안 움직이거나 맞으면 멈춘다
## - 반사 등잔 (2026-12-16, light_slot.items.reflector_lamp): 거울로 빛을 커서 쪽 60° 부채꼴 15m에 모은다.
##   둘레는 2m만(밤 시야는 빛 없는 시야 그대로 흑백). 부채꼴 안(+둘레 3m)의 망자만 불빛을 보고(seen_from),
##   빛 줄기를 망자에게 비추면(12m 안, 벽에 안 막힘) 그 망자가 알아챈다(붉은 눈)
## - 켠 횃불 던지기 (2026-12-16, throwables.json throw_torch): 켠 횃불이 있을 때 C를 0.5초 누르고 있으면
##   커서 쪽(8m, 벽 앞)으로 던진다(ThrownTorch). 테오 쪽은 어두워지고, 빛 칸엔 가방의 다음 횃불을 꺼진 채 단다.
##   그래서 켠 횃불이 있을 때 C로 끄기는 뗄 때 된다 (0.5초 전에 떼면 끄기)
## 빛 칸 내용: GameState.equipment["light"] = {"id": "torch", "burn_left_s": 남은 초} 또는 {"id": "lantern", "fuel": 0~100}

const LURE_GROUP := "light_lure"

## 주황 빛 웅덩이 세기 (PointLight2D energy)
@export var glow_energy: float = 0.8
## 테오가 "기름이 다 돼 간다." 말풍선을 띄우는 남은 비율 (0이 되기 직전)
@export var bark_at: float = 0.05
## 빛이 달린 높이 (발밑에서 허리까지)
@export var glow_offset: Vector2 = Vector2(0, -24)

var lit: bool = false
var _embers: CPUParticles2D         # 횃불의 불티 (fx.json torch_embers)
var _glow: PointLight2D
var _time: float = 0.0
var _wobble: float = 0.0   # 지금 일렁임 (-1 ~ 1)
var _lighting_left: float = 0.0  # 부싯돌로 불붙이는 중 (초)
var _pour_left: float = 0.0      # 기름 붓는 중 (초)
var _warned_low: bool = false
var _barked: bool = false
var _craft_left: float = 0.0   # 횃불 만드는 중 (초)
var _round_tex: Texture2D       # 둥근 빛 그림
var _cone_tex: Texture2D        # 부채꼴 빛 그림 (반사 등잔)
var _beam_check_left: float = 0.0
var _c_hold: float = -1.0   # 켠 횃불이 있을 때 C를 누르고 있는 시간 (-1 = 안 누름)
## 빛 줄기에 망자가 닿았나 살피는 간격 (초)
@export var beam_check_s: float = 0.15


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
	_round_tex = tex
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


## 지금 시야 반경 (미터). 꺼져 있거나 빛이 없으면 0 → 밤 시야는 빛 없음(5m 흑백)
## 반사 등잔은 둘레(around_m 2m)만. 앞쪽 부채꼴은 cone_length_m()
func vision_radius_m() -> float:
	if not lit:
		return 0.0
	if is_cone():
		return float(item().get("around_m", 2.0))
	return float(item().get("radius_m", 0.0))


## 둘레 동그라미를 컬러로 보이나 (반사 등잔은 부채꼴만 컬러, 둘레는 흐릿한 흑백)
func shows_color() -> bool:
	return lit and bool(item().get("color", true)) and not is_cone()


## 앞쪽으로 모으는 빛인가 (반사 등잔)
func is_cone() -> bool:
	return str(item().get("shape", "")) == "cone"


## 부채꼴 길이 (미터, 꺼져 있거나 부채꼴 빛이 아니면 0)
func cone_length_m() -> float:
	return float(item().get("radius_m", 12.0)) if lit and is_cone() else 0.0


## 빛줄기를 받은 망자가 알아채는 거리 (미터). 보이는 길이(cone_length_m)와는 따로다
func beam_alert_m() -> float:
	return float(item().get("attracts_undead_m", 12.0)) if lit and is_cone() else 0.0


## 부채꼴 반각 (라디안)
func cone_half_rad() -> float:
	return deg_to_rad(float(item().get("cone_deg", 60))) / 2.0


## 빛을 비추는 방향 = 테오가 바라보는 방향 (커서 쪽, Player.get_aim_direction)
func beam_dir() -> Vector2:
	var p := get_parent() as Player
	return p.get_aim_direction() if p else Vector2.RIGHT


## 자리 pos가 빛 줄기 부채꼴 안인가 (길이 len_px 안, 각도 안)
func in_beam(pos: Vector2, len_px: float) -> bool:
	var v := pos - global_position
	return v.length() <= len_px and absf(beam_dir().angle_to(v)) <= cone_half_rad()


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
	var made := int(c.get("makes", 1))
	# 빛 칸이 비었으면 바로 단다, 아니면 가방으로
	if GameState.equipment.get("light", {}).is_empty():
		GameState.equipment["light"] = {"id": "torch"}
		made -= 1
	if made > 0:
		GameState.bag_add("torch", made)
	Toast.say(get_tree(), tr("TOAST_TORCH_MADE"))
	print("횃불을 만들었다 (가방 횃불 %d)" % GameState.bag_count("torch"))


## C: 켠 횃불이면 0.5초 누르고 있기 = 던지기, 그 전에 떼면 끄기. 아니면 누르는 순간 켜기·끄기
func _light_key(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_light"):
		if lit and _is_torch():
			_c_hold = 0.0
		else:
			toggle()
		return
	if _c_hold < 0.0:
		return
	if not Input.is_action_pressed("toggle_light"):
		_c_hold = -1.0
		toggle()  # 짧게 눌렀다: 끄기
		return
	_c_hold += delta
	if _c_hold >= float(GameData.get_throwable("throw_torch").get("hold_s", 0.5)):
		_c_hold = -1.0
		if not throw_torch():
			toggle()


## 켠 횃불을 커서 쪽으로 던진다. 던졌으면 true
func throw_torch() -> bool:
	var p := get_parent() as Player
	if p == null or not lit or not _is_torch():
		return false
	if (p.health and (p.health.is_down() or p.health.is_pushed())) or (p.dodge and p.dodge.is_rolling()) \
			or (p.attack and p.attack.is_attacking()):
		return false
	var rule := GameData.get_throwable("throw_torch")
	var from := p.global_position
	var dir := p.get_global_mouse_position() - from
	var range_px := float(rule.get("throw_range_m", 8)) * NoiseBus.METER
	if dir.length() > range_px:
		dir = dir.normalized() * range_px
	if dir.length() < 8.0:
		dir = p.get_aim_direction() * range_px
	var to := from + dir
	var q := PhysicsRayQueryParameters2D.create(from + Vector2(0, -4), to + Vector2(0, -4), 1)
	q.exclude = [p.get_rid()]
	var hit := p.get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		to = hit["position"] + Vector2(0, 4) - dir.normalized() * 6.0  # 벽 앞에 떨어진다
	var t := ThrownTorch.new()
	t.from = from + Vector2(0, -2)
	t.to = to
	t.burn_left = minf(float(rule.get("ground_burn_s", 60)), float(GameState.equipment["light"].get("burn_left_s", 60.0)))
	t.flight_s = clampf(from.distance_to(to) / (16.0 * NoiseBus.METER), 0.2, 0.6)
	# 던지는 걸 본 망자는 불이 아니라 테오를 쫓는다 (던지는 소리 1m)
	for body in get_tree().get_nodes_in_group("targetable"):
		var u := body as Undead
		if u and u.sees_player_now():
			print("%s: 던지는 걸 봤다 — 테오를 쫓음" % u.name)
			u.alert_to(from)
	NoiseBus.make_noise(from, 1.0)
	p.get_parent().add_child(t)
	# 손의 횃불은 없어진다: 가방의 다음 횃불을 꺼진 채 단다 (테오 쪽은 어두워짐)
	set_lit(false)
	if GameState.bag_take("torch"):
		GameState.equipment["light"] = {"id": "torch"}
	else:
		GameState.equipment["light"] = {}
	_warned_low = false
	_barked = false
	print("켠 횃불 던짐 → %s (%.0f초 탐, 남은 횃불 %d)" % [to.round(), t.burn_left, GameState.bag_count("torch")])
	return true


## 시험용 F7: 절반쯤 탄 횃불을 켠 채 단다 (빛 칸 원형 덮개 시험)
func _debug_half_torch() -> void:
	var full := float(GameData.player.get("light_slot", {}).get("fuel", {}).get("per_item", {}).get("torch", {}).get("burn_min", 20)) * 60.0
	GameState.equipment["light"] = {"id": "torch", "burn_left_s": full * 0.5}
	_warned_low = false
	_barked = false
	set_lit(true)
	print("시험: 절반 탄 횃불 (%.0f초 남음)" % (full * 0.5))


## 시험용 F4: 빛 칸을 횃불 → 등불 → 광부의 등잔 → 반사 등잔으로 바꿔 단다 (새것, 기름 가득)
func _debug_cycle() -> void:
	var order := ["torch", "lantern", "miner_lamp", "reflector_lamp"]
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
	_update_burn_fx()
	if lit:
		_glow.color = Color.html(str(item().get("light_color", "#ffa040")))
		_apply_wobble()
	print("빛: ", "켬" if lit else "끔")


## 불이 붙는 순간: 짧은 화륵 한 번 (sfx_cues.json light_torch·light_lantern). 켜져 있는 동안은 조용하고, 횃불이면 불티만
func _update_burn_fx() -> void:
	if _embers:
		ParticleFx.fade_out(_embers)
		_embers = null
	if not lit:
		return
	SfxCue.play(self, global_position, "light_torch" if _is_torch() else "light_lantern")
	if _is_torch():
		_embers = ParticleFx.attach(self, glow_offset, "torch_embers")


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
	if is_cone():
		# 부채꼴 그림의 반지름(128px)이 부채꼴 길이가 되게. 커서 쪽으로 돌린다
		_glow.texture = _cone_texture()
		_glow.texture_scale = cone_length_m() * NoiseBus.METER / 128.0
		_glow.rotation = beam_dir().angle()
		return
	_glow.texture = _round_tex
	_glow.rotation = 0.0
	_glow.texture_scale = vision_radius_m() * NoiseBus.METER * 2.0 / 256.0 * (1.0 + f * 0.3 * _wobble)


## 부채꼴 빛 그림 (한 번만 만든다): 가운데에서 오른쪽으로 60° 부채꼴, 멀어질수록 옅게 + 둘레 작은 동그라미
func _cone_texture() -> Texture2D:
	if _cone_tex:
		return _cone_tex
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var half := cone_half_rad()
	var around := float(item().get("around_m", 2.0)) / maxf(1.0, float(item().get("radius_m", 12.0)))
	for y in n:
		for x in n:
			var v := Vector2(x - n / 2.0, y - n / 2.0) / (n / 2.0)  # -1 ~ 1, 가운데 0
			var d := v.length()
			var a := 0.0
			if d < 1.0 and absf(v.angle()) < half:
				var edge := clampf((half - absf(v.angle())) / 0.12, 0.0, 1.0)
				a = (1.0 - d) * edge
			if d < around:
				a = maxf(a, 0.5 * (1.0 - d / around))  # 둘레 2m 희미하게
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_cone_tex = ImageTexture.create_from_image(img)
	return _cone_tex


func _process(delta: float) -> void:
	_light_key(delta)
	if Input.is_action_just_pressed("debug_light_cycle"):
		_debug_cycle()
	if Input.is_action_just_pressed("debug_half_torch"):
		_debug_half_torch()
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
	if is_cone():
		_beam_check_left -= delta
		if _beam_check_left <= 0.0:
			_beam_check_left = beam_check_s
			_beam_alerts()


## 빛 줄기를 망자에게 비추면 그 망자가 알아챈다 (부채꼴 12m 안, 테오와 망자 사이가 벽에 안 막힘)
func _beam_alerts() -> void:
	var space := get_world_2d().direct_space_state
	var len_px := beam_alert_m() * NoiseBus.METER
	for body in get_tree().get_nodes_in_group("targetable"):
		var u := body as Undead
		if u == null or u.state != HitBody.State.STAND or u.awareness() == "alerted":
			continue
		if not u.faces_point(global_position):
			continue  # 등을 돌린 망자는 빛줄기를 받아도 모른다 (by_light.reflector_lamp beam_face)
		if not in_beam(u.global_position, len_px):
			continue
		var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -4), u.global_position + Vector2(0, -4), 1)
		if not space.intersect_ray(q).is_empty():
			continue  # 벽에 막혀 빛이 안 닿는다
		print("%s: 빛 줄기에 비침 → 알아챔" % u.name)
		u.alert_to(global_position)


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


## 망자를 부르는 방식의 이름 (light_seen_by_los.by_light의 키): 지금 단 빛의 id
func lure_kind() -> String:
	return str(GameState.equipment.get("light", {}).get("id", "torch"))


## 망자·짐승·박쥐가 이 빛에 반응하는 둘레 (시야선 검사, 불을 무서워하는 거리). 테오에게 보이는 시야(vision_radius_m)와는 따로다
func vision_radius_px() -> float:
	return (float(item().get("react_radius_m", vision_radius_m())) if lit else 0.0) * NoiseBus.METER


## 망자가 오는 곳 = 테오 (빛이 따라 움직인다)
func lure_point() -> Vector2:
	return global_position


## 불 둘레를 서성이지 않고 바로 온다
func lure_pace_m() -> float:
	return 0.5
