class_name PlayerSteps
extends Node
## 발소리·숨소리와 달리기 (1-12-1 1단계). 테오(Player)의 자식 노드 "Steps" (Player._ready에서 만든다).
## 규칙 (docs/game_data.md "1-1" 소리 표, data/player.json noise_m·sprint, vitals_2026_12_08.stamina.cost.sprint_per_s):
##   - 걸으면 step_interval_s마다 발소리 (낮 1m · 밤 5m), 달리면 더 크게 (낮 3m · 밤 8m)
##   - 가만히 서 있으면 breath_interval_s마다 숨소리 (낮 0 · 밤 1.5m) — 밤엔 숨까지 듣는다
##   - 구르기는 구를 때 한 번 (낮 3m · 밤 6m)
##   - Shift(sprint)를 누르고 있으면 걷기 × 1.6. 빵 기운을 초당 8 쓴다 (CLAUDE.md "Shift 달리기, 빵 기운을 씀")
##     기운이 바닥나면 걷기로 돌아오며 헉헉(gasp: 낮 2m · 밤 4m)
##   - 공격·막기·패링·구르기 중에는 달리지 않는다 (sprint.no_attack_block_hide)
##   - 부딪힘 (2026-12-16, noise_m.bump): 걷거나 달리다 벽·물건에 정면(45° 안쪽)으로 부딪히면 '쿵'
##     걷기 낮 2.5m·밤 7m, 달리기 낮 5m·밤 12m. 쇠·항아리·병은 1.5배('쨍그랑'). 벽을 따라 미끄러지면 안 남,
##     같은 물건은 1초에 한 번, 숨을 곳(HidingSpot)은 붙어도 소리 안 남. Player가 움직인 뒤 check_bump()를 부른다
##   - 앉기와 살금 걷기 (2026-12-17, player.json crouch·sneak):
##     Ctrl 한 번 = 앉기(어디서든), 한 번 더 = 일어서기. 앉은 채 WASD = 살금 걷기 (초당 1.6m,
##     발소리 낮 0.5m·밤 2m, 부딪힘·소리 나는 바닥 40%, 낮은 물건에도 가려짐(Player.is_low), 기운 안 씀).
##     숨을 곳 뒤에서 앉아 멈추면 저절로 숨는다(숨 참기). 속에 숨는 곳 옆에서 Ctrl = 들어가기(0.5초).
##     앉아 있다가 달리기·공격·구르기·막기·패링을 누르면 0.2초 만에 일어서며 그 동작
##     (공격·구르기·패링은 일어선 뒤 한 번 대신 눌러 준다. 달리기·막기는 누르고 있으면 그대로 이어진다)
## 소리는 Player.make_noise(kind)로 낸다 → NoiseBus → 반경 안 망자가 그 자리로 와서 수색.

## 걸을 때 발소리 간격 (초)
@export var step_interval_s: float = 0.5
## 가만히 있을 때 숨소리 간격 (초)
@export var breath_interval_s: float = 1.0

var is_sprinting: bool = false
var is_sneaking: bool = false   # 앉은 채 움직이는 중
var is_crouched: bool = false   # 앉아 있다 (Ctrl 한 번). 숨어 있는 동안도 true
var _stand_left: float = 0.0     # 달리기·공격 등을 눌러 일어서는 중 (초)
var _replay: String = ""         # 일어선 뒤 대신 눌러 줄 동작 (attack / dodge / parry)
var _replay_release: String = "" # 다음 프레임에 뗄 동작
var _player: Player
var _sprint: Dictionary = {}
var _step_left: float = 0.0
var _breath_left: float = 0.0
var _was_rolling: bool = false
var _ground: TileMapLayer      # 맵의 바닥 타일 (발소리 고르기)
var _bumped: Dictionary = {}   # 부딪힌 물건 id → 남은 시간 (같은 물건 1초에 한 번)


func _ready() -> void:
	_player = get_parent() as Player
	_sprint = GameData.player.get("sprint", {})
	if _player.stamina:
		_player.stamina.breath_started.connect(_on_out_of_breath)


## 이동 속도에 곱할 값: 달리면 1.6, 살금 걸으면 0.4 (초당 1.6m), 아니면 1. 가방이 다 차면 거기에 0.8
func speed_mult() -> float:
	var heavy := float(_when_full().get("walk_mult", 0.8)) if GameState.bag_full() else 1.0
	if is_sneaking:
		return float(_sneak().get("speed_mult", 0.4)) * heavy
	return float(_sprint.get("speed_mult", 1.6)) if is_sprinting else heavy


## 가방이 다 찼을 때의 규칙 (player.json bag.slot_system.when_full)
func _when_full() -> Dictionary:
	return GameData.player.get("bag", {}).get("slot_system", {}).get("when_full", {})


func _sneak() -> Dictionary:
	return GameData.player.get("sneak", {})


func _crouch() -> Dictionary:
	return GameData.player.get("crouch", {})


## 앉아 있거나 일어서는 중이면 공격·막기·패링·구르기를 못 한다 (누르면 일어선 뒤 한다)
func blocks_combat() -> bool:
	return is_crouched or _stand_left > 0.0


## Ctrl·앉기를 쓸 수 있는 때: 쓰러지거나 구르거나 다른 자세(기도 등) 중이 아닐 때
func _can_crouch() -> bool:
	var p := _player
	if p.pose != "" or (p.health and (p.health.is_down() or p.health.is_pushed())):
		return false
	return not (p.dodge and p.dodge.is_rolling())


## 앉는다 / 일어선다 (숨어 있으면 숨기도 끝낸다. 일어설 때 소리 없음)
func set_crouched(on: bool) -> void:
	if not on and _player.is_hidden():
		_player.hiding.stand_up()
	if is_crouched == on:
		return
	is_crouched = on
	is_sneaking = is_sneaking and on
	_player.queue_redraw()
	print("앉음" if on else "일어섬")


## Ctrl 한 번: 숨어 있으면 일어서기, 속에 숨는 곳 옆이면 들어가기, 아니면 앉기·일어서기
func _on_ctrl() -> void:
	var p := _player
	if p.is_hidden():
		set_crouched(false)
		return
	var near := p.interact.current as HidingSpot if p.interact else null
	if near and near.hide_kind == "inside" and p.hiding:
		is_crouched = true
		p.hiding.hide_in(near)
		return
	set_crouched(not is_crouched)


## 앉아 있다가 달리기·공격·구르기·막기·패링을 눌렀다: 0.2초 만에 일어서며 그 동작
func stand_for(action: String) -> void:
	set_crouched(false)
	_stand_left = float(_crouch().get("stand_s", 0.2))
	if action in ["attack", "dodge", "parry"]:
		_replay = action
	print("일어서며 %s (%.1f초)" % [action, _stand_left])


## 앉아 멈췄을 때 붙어 있는 '뒤에 숨기' 숨을 곳 (없으면 null)
func _cover_here() -> HidingSpot:
	for node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var s := node as HidingSpot
		if s and s.enabled and s.hide_kind == "behind" \
				and s.global_position.distance_to(_player.global_position) <= s.get_range_px():
			return s
	return null


## 일어서며 하려던 동작을 대신 눌러 주는 중인가 (진짜 클릭과 구별)
func is_replaying() -> bool:
	return _replay_release != ""


## 지금 달릴 수 있는가: Shift를 누르고, 움직이고, 다른 행동 중이 아니고, 기운이 있을 때
func _want_sprint(moving: bool) -> bool:
	if not moving or not Input.is_action_pressed("sprint"):
		return false
	if GameState.bag_full() and not bool(_when_full().get("sprint", false)):
		return false  # 가방이 다 차 무겁다
	var p := _player
	if p.click_move and p.click_move.is_moving():
		return false  # 클릭 이동은 늘 걷는 속도
	if p.pose != "" or (p.health and (p.health.is_down() or p.health.is_pushed())):
		return false
	if (p.dodge and p.dodge.is_rolling()) or (p.attack and p.attack.is_attacking()) \
			or (p.block and p.block.is_blocking()) or (p.parry and p.parry.is_parrying()):
		return false
	return p.stamina == null or p.stamina.can_act()


## 부딪힘 소리: 움직이려던 방향(want)과 부딪힌 면이 정면으로 마주 보면 소리를 낸다 (move_and_slide 뒤에 부른다)
func check_bump(want: Vector2, delta: float) -> void:
	for id in _bumped.keys():
		_bumped[id] -= delta
		if _bumped[id] <= 0.0:
			_bumped.erase(id)
	if want.length() < 1.0 or (_player.dodge and _player.dodge.is_rolling()):
		return
	var rule: Dictionary = GameData.player.get("noise_m", {}).get("bump", {})
	var dir := want.normalized()
	for i in _player.get_slide_collision_count():
		var hit := _player.get_slide_collision(i)
		if PhysicsServer2D.body_get_collision_layer(hit.get_collider_rid()) == WaterArea.LAYER:
			continue  # 물에 막힌 것은 부딪힌 게 아니다: 소리 없음
		var body := hit.get_collider() as Node
		if body == null:
			continue
		# 정면: 이동 방향과 면의 바깥쪽(법선)이 45° 안쪽으로 마주 봄. 비스듬히 미끄러지면 안 남
		if dir.dot(-hit.get_normal()) < cos(deg_to_rad(45.0)):
			continue
		var owner_node: Node = body if body.get_parent() == null else body.get_parent()
		if bool(rule.get("hide_spot_exempt", true)) and (body is HidingSpot or owner_node is HidingSpot):
			continue  # 숨을 곳: 몸을 낮추고 조심히 붙는 것으로 친다
		if body is RoofHouse and (body as RoofHouse).near_ladder(_player.global_position):
			continue  # 사다리를 붙잡으려고 다가선 것
		var id := body.get_instance_id()
		if _bumped.has(id):
			continue
		_bumped[id] = 1.0
		var entry: Dictionary = rule.get("sprint" if is_sprinting else "walk", {})
		var meters := float(entry.get("night" if GameState.is_night else "day", 0.0))
		if is_sneaking:
			meters *= float(_sneak().get("bump_noise_mult", 0.4))  # 살금 걸으면 40%
		var mat := _material_of(body)
		var loud: bool = mat in rule.get("loud_materials", [])
		if loud:
			meters *= float(rule.get("loud_material_mult", 1.5))
		print("부딪힘: %s (%s) — %.1fm%s" % [body.name if body.get_parent() == null else owner_node.name + "/" + body.name, mat if mat != "" else "보통", meters, " 쨍그랑" if loud else " 쿵"])
		if meters > 0.0:
			NoiseBus.make_noise(hit.get_position(), meters)


## 부딪힌 물건의 재질: 몸이나 그 부모의 material_kind (ColorProp 등). 없으면 ""
func _material_of(body: Node) -> String:
	for n in [body, body.get_parent()]:
		if n != null and "material_kind" in n:
			return str(n.get("material_kind"))
	return ""


func _physics_process(delta: float) -> void:
	var p := _player
	var input := p.move_input()  # WASD 또는 클릭 이동
	var moving := input != Vector2.ZERO and p.velocity.length() > 1.0
	# 일어선 뒤 대신 눌러 준 동작은 다음 프레임에 뗀다
	if _replay_release != "":
		Input.action_release(_replay_release)
		_replay_release = ""
	if _stand_left > 0.0:
		_stand_left = maxf(0.0, _stand_left - delta)
		if _stand_left <= 0.0 and _replay != "":
			Input.action_press(_replay)  # 일어서며 하려던 동작
			_replay_release = _replay
			_replay = ""
	# Ctrl 한 번 = 앉기·일어서기 (crouch.toggle)
	if _can_crouch():
		if Input.is_action_just_pressed("crouch"):
			_on_ctrl()
		elif is_crouched:
			for a: String in ["sprint", "attack", "dodge", "block", "parry"]:
				if a == "attack" and p.click_move and p.click_move.claimed:
					continue  # 이 클릭은 이동: 앉은 채로 간다
				if a in _crouch().get("stand_on", []) and Input.is_action_just_pressed(a):
					stand_for(a)
					break
	# 숨어 있다가 움직이면: 숨기만 풀고 앉은 채 살금 걷기로 (속에서는 들어간 자리로 나온다)
	if p.is_hidden() and input != Vector2.ZERO and p.hiding.can_leave():
		p.hiding.stand_up()
	var was_sneaking := is_sneaking
	is_sneaking = is_crouched and not p.is_hidden() and input != Vector2.ZERO and _can_crouch()
	# 숨을 곳 뒤에서 앉아 멈추면 저절로 숨는다 (crouch.hide_behind)
	if is_crouched and not p.is_hidden() and input == Vector2.ZERO and p.hiding and _can_crouch():
		var cover := _cover_here()
		if cover:
			p.hiding.hide_in(cover)
	is_sprinting = not is_crouched and _stand_left <= 0.0 and _want_sprint(moving)
	if is_sneaking != was_sneaking:
		p.queue_redraw()  # 몸 낮춤·펴기
	if is_sprinting and p.stamina:
		p.stamina.spend(float(GameData.player.get("vitals_2026_12_08", {}).get("stamina", {}) \
			.get("cost", {}).get("sprint_per_s", 8)) * delta)

	# 구르기: 시작하는 순간 한 번
	var rolling := p.dodge != null and p.dodge.is_rolling()
	if rolling and not _was_rolling:
		p.make_noise("dodge")
		SfxCue.play(p.get_parent(), p.global_position, "roll")
		_dust("roll_dust", -p.dodge.get_dodge_dir())
	_was_rolling = rolling
	if rolling or (p.health and p.health.is_down()):
		return

	if moving:
		_breath_left = 0.0
		_step_left -= delta
		if _step_left <= 0.0:
			# 살금 걸음은 걸음이 느려(그림 0.6배) 간격이 길다
			_step_left = step_interval_s / (0.6 if is_sneaking else 1.0)
			var how := "sneak" if is_sneaking else ("sprint" if is_sprinting else "walk")
			p.make_noise(how)
			_step_fx(how)
	else:
		_step_left = 0.0  # 다시 걷기 시작하면 첫 걸음에 바로 소리
		_breath_left -= delta
		if _breath_left <= 0.0:
			_breath_left = breath_interval_s
			p.make_noise("breathing_still")  # 낮 0 = 소리 없음, 밤 1.5m


# ---------------------------------------------------------------- 바닥별 발소리·흙먼지 (귀로 듣는 소리. 망자가 듣는 거리는 make_noise)

## 한 걸음: 바닥에 맞는 소리(data/sfx_cues.json footsteps), 달리면 흙먼지도
func _step_fx(how: String) -> void:
	var p := _player
	var volume: Variant = SfxCue.data().get("footsteps", {}).get("volume_db", {}).get(how)  # null = 이 걸음은 소리 없음
	if volume != null and Settings.step_volume > 0.0:
		SfxCue.play(p.get_parent(), p.global_position, "step_" + floor_kind(), float(volume) + linear_to_db(Settings.step_volume))
	if how == "sprint":
		_dust("run_dust", -p.velocity.normalized() + Vector2(0, -0.6))


func _dust(id: String, dir: Vector2) -> void:
	if _player.is_elevated() or floor_kind() == "water":
		return  # 지붕 위·물웅덩이에서는 흙먼지가 없다
	ParticleFx.burst(_player.get_parent(), _player.global_position + Vector2(0, -2), id, dir)


## 지금 밟은 바닥: dirt / grass / stone / wood / water / straw / glass / gravel
func floor_kind() -> String:
	var rules: Dictionary = SfxCue.data().get("footsteps", {})
	var at := _player.global_position + Vector2(0, -2)  # 발밑
	if _player.is_elevated():
		return str(rules.get("on_roof", "wood"))
	for n in get_tree().get_nodes_in_group(NoisyFloor.GROUP):
		var nf := n as NoisyFloor
		if nf and nf.has_at(at):
			return str(rules.get("noisy_floor", {}).get(nf.floor_type, "dirt"))
	var crop := CropField.find(get_tree())
	if crop and crop.has_at(at):
		return str(rules.get("crop_field", "straw"))
	if PlayerWater.kind_at(get_tree(), at) == "shallow":
		return "water"
	if get_tree().get_first_node_in_group("dark_dungeon"):
		return str(rules.get("dark_dungeon", "stone"))
	if not is_instance_valid(_ground) and get_tree().current_scene:
		_ground = get_tree().current_scene.find_child("Ground", true, false) as TileMapLayer
	if _ground:
		var tile := _ground.get_cell_atlas_coords(_ground.local_to_map(_ground.to_local(at)))
		return str(rules.get("tiles", {}).get(str(tile.x), rules.get("default", "dirt")))
	return str(rules.get("default", "dirt"))


## 기운이 바닥났다 (달리다가든 싸우다가든): 헉헉
func _on_out_of_breath() -> void:
	is_sprinting = false
	_player.make_noise("gasp")
	print("헉헉 — 숨이 찬 소리 (gasp)")
