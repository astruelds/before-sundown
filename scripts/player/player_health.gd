class_name PlayerHealth
extends Node
## 테오의 HP·맞기·쓰러짐. 테오(Player)의 자식 노드 "Health".
## HP 값은 GameState.energy / energy_max에 둔다 (저장되는 값, 화면에는 "HP").
## 규칙 (docs/game_data.md "에너지와 쓰러짐", weapons.json hit_reaction.teo, armors.json durability_rules):
##   - 맞으면 HP가 공격력 × (1 − 방어)만큼 준다. 방어 = 갑옷 방어 + 레벨 성장 + 방어 포인트 (더하기), 최대 armors.json defense_cap
##     막았으면 그 전에 막기가 피해를 줄여 놓는다 (PlayerBlock). 구르기 무적·패링이면 여기까지 오지 않는다
##   - 막지 않고 맞으면 갑옷이 공격력 ÷ (방어×100)만큼 닳는다 (0.2~5). 0이면 찢어져 방어 절반
##   - 맞은 뒤 0.6초 무적(깜빡임). 몬스터 등급만큼 뒤로 밀린다 (막으면 절반, 방패 30%, 튕겨내면 안 밀림)
##   - 막지 않고 맞으면 하던 공격·쳐내기가 끊기고, 밀리는 동안(0.15초)은 움직이지 못한다
##   - HP 0 → 쓰러짐 → 잠시 뒤 화면이 어두워지고 다시 시작 지점에서 HP 가득으로 일어난다 (벌칙 없음)

signal hp_changed(hp: float, hp_max: float)
signal went_down
signal respawned

## 쓰러진 뒤 화면이 어두워지기 시작할 때까지 (초)
@export var down_wait_s: float = 1.2
## 어두워지는 데·밝아지는 데 걸리는 시간 (초)
@export var fade_s: float = 0.6
## 무적 동안 깜빡이는 빠르기 (초당 번)
@export var blink_hz: float = 12.0

## 다시 시작하는 곳. 지금은 맵을 시작한 자리. 1-10 쉼터에서 "쉬었다"면 거기로 바뀐다.
var respawn_point: Vector2 = Vector2.ZERO

var _player: Player
var _invuln_left: float = 0.0
var _push_left: float = 0.0
var _push_velocity: Vector2 = Vector2.ZERO
var _down: bool = false
var _fade: ColorRect
var _since_combat: float = 99.0   # 마지막으로 맞거나 공격한 뒤 지난 시간
var _regen_time: float = 0.0      # 배불러 회복: 다음 +1까지 모은 시간


func _ready() -> void:
	_player = get_parent() as Player
	respawn_point = _player.global_position
	_player.ready.connect(func():
		if _player.attack:
			_player.attack.swung.connect(func(_n: int): mark_combat()))  # 공격하면 "싸우는 중"
	# 화면 전체를 덮는 검은 판 (평소엔 투명). CanvasLayer = 카메라와 상관없이 화면에 붙는 층
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)


func _teo_rules() -> Dictionary:
	return GameData.weapons_all.get("hit_reaction", {}).get("teo", {})


func is_down() -> bool:
	return _down


func is_invulnerable() -> bool:
	return _invuln_left > 0.0 or _down


## 밀리는 동안은 이 속도로만 움직인다
func is_pushed() -> bool:
	return _push_left > 0.0


func get_push_velocity() -> Vector2:
	return _push_velocity


## 맞은 뒤 무적으로 깜빡이는 중인가
func is_blinking() -> bool:
	return _invuln_left > 0.0 and not _down


## 무적 깜빡임: 보일 때 true
func blink_visible() -> bool:
	if _invuln_left <= 0.0 or _down:
		return true
	return int(_invuln_left * blink_hz * 2.0) % 2 == 0


## 지금 방어율 (0~cap). 2026-12-14 새 규칙 (player.json experience.stats.defense): 모두 더하기
##   갑옷 방어 (찢어지면 절반, 밤엔 성물이 아닌 갑옷 절반) + 레벨 성장 0.5% × (레벨 − 1) + 방어 포인트 (소프트캡: 50P까지 1P = 0.2%, 100P까지 0.1%, 그 뒤 0.05%)
##   합이 armors.json defense_cap(70%)을 넘지 않는다. 갑옷이 없어도 레벨·포인트 몫은 들어간다
## vs_undead: 망자·망령에게 맞을 때 → 신성 갑옷은 방어 × (1 + 신성 옵션, 낮엔 30%) (weapons.json holy_rule.armor_ko)
func get_defense(vs_undead: bool = false) -> float:
	var defense := 0.0
	var slot: Dictionary = GameState.equipment.get("armor", {})
	var armor := GameData.get_armor(slot.get("id", "")) if not slot.is_empty() else {}
	if not armor.is_empty():
		defense = float(armor.get("defense", 0.0))
		if slot.has("durability") and float(slot["durability"]) <= 0.0:
			defense *= float(GameData.armors_all.get("durability_rules", {}).get("at_zero", {}).get("defense_mult", 0.5))
		if GameState.is_night and not armor.get("holy", false):
			defense *= float(_night_rules().get("non_holy_armor_defense_mult", 0.5))  # 밤엔 성물이 아닌 갑옷 방어가 절반 (1-12)
		if vs_undead and armor.get("holy", false):
			defense *= 1.0 + GameData.holy_pct(float(armor.get("holy_power", 0.0))) * GameData.holy_time_ratio()
	var growth: Dictionary = GameData.player.get("experience", {}).get("level", {}).get("auto_stat_growth", {})
	defense += float(growth.get("defense_add_per_level", 0.005)) * float(GameState.level - 1)
	defense += GameData.stat_bonus("defense", int(GameState.own_stats.get("defense", 0)))
	return clampf(defense, 0.0, float(GameData.armors_all.get("defense_cap", 0.7)))


## 막기·패링을 거친 뒤의 info로 HP를 줄인다. 실제로 깎인 HP를 돌려준다.
func apply_hit(info: Dictionary) -> float:
	if is_invulnerable():
		return 0.0
	mark_combat()
	var block: String = info.get("block", "hit")
	var dmg := float(info.get("damage", 0.0)) * (1.0 - get_defense(_is_undead(info.get("attacker"))))
	if block == "hit":
		_wear_armor(float(info.get("damage", 0.0)))
	GameState.energy = maxf(0.0, GameState.energy - dmg)
	hp_changed.emit(GameState.energy, GameState.energy_max)

	if block in ["deflect", "parry"]:
		return dmg  # 튕겨냄: 밀리지도, 무적도 없음
	var rules := _teo_rules()
	_invuln_left = float(rules.get("invuln_s", 0.6))
	# 밀림: 때린 몬스터 등급만큼 (막으면 줄어든다)
	var attacker := info.get("attacker") as HitBody
	var rank: String = attacker.rank if attacker else "normal"
	var push_m := float(rules.get("push_m_by_rank", {}).get(rank, 0.5))
	if block == "weapon":
		push_m *= float(rules.get("block_mult", 0.5))
	elif block == "shield":
		push_m *= float(rules.get("shield_block_mult", 0.3))
	var push_time := float(rules.get("push_time_s", 0.15))
	var dir: Vector2 = info.get("dir", Vector2.ZERO)
	# 튕겨 나감 (멧돼지 돌진, undead.json charge.throw_m): 더 멀리, 조금 더 오래
	if float(info.get("throw_m", 0.0)) > 0.0:
		push_m = float(info["throw_m"])
		push_time *= 2.0
	_push_left = push_time
	_push_velocity = dir.normalized() * push_m * NoiseBus.METER / push_time
	if block == "hit" and _player.attack:
		_player.attack.reset_combo()  # 맞으면 하던 공격이 끊긴다
	if GameState.energy <= 0.0:
		_go_down()
	return dmg


## 때린 쪽이 사람이 아닌 적인가 (신성 갑옷은 사람에게 안 통한다)
func _is_undead(by: Variant) -> bool:
	return by is Undead and not (by is Brawler and (by as Brawler).is_human())


func _wear_armor(attack: float) -> void:
	var slot: Dictionary = GameState.equipment.get("armor", {})
	if slot.is_empty():
		return
	var armor := GameData.get_armor(slot.get("id", ""))
	if armor.is_empty() or not armor.has("durability") or float(armor.get("defense", 0.0)) <= 0.0:
		return  # 천옷: 내구도 없음
	if not slot.has("durability"):
		slot["durability"] = float(armor["durability"])
	var r: Dictionary = GameData.armors_all.get("durability_rules", {})
	var wear := clampf(attack / (float(armor["defense"]) * 100.0), float(r.get("hit_min", 0.2)), float(r.get("hit_max", 5)))
	slot["durability"] = maxf(0.0, float(slot["durability"]) - wear)


## 최근 window_s초 안에 맞거나 공격했나 (음식 HP 절반 규칙, vitals_2026_12_08.hp.eat.combat_window_s)
func in_combat(window_s: float) -> bool:
	return _since_combat < window_s


## 싸우는 중이라고 표시 (맞거나 공격할 때). 배불러 HP가 차는 것이 잠시 멈춘다
func mark_combat() -> void:
	_since_combat = 0.0
	_regen_time = 0.0


func _physics_process(delta: float) -> void:
	_invuln_left = maxf(0.0, _invuln_left - delta)
	_push_left = maxf(0.0, _push_left - delta)
	_since_combat += delta
	_well_fed_regen(delta)


## 배가 부르면(공복률 70% 이상) 싸우지 않을 때 HP가 5초에 1씩 저절로 찬다
## (player.json vitals_2026_12_08.hp.well_fed_regen: fullness_at_least 70, hp_per_5s 1, out_of_combat_s 4)
func _well_fed_regen(delta: float) -> void:
	var r: Dictionary = GameData.player.get("vitals_2026_12_08", {}).get("hp", {}).get("well_fed_regen", {})
	if _down or GameState.energy >= GameState.energy_max \
			or GameState.hunger < float(r.get("fullness_at_least", 70)) \
			or _since_combat < float(r.get("out_of_combat_s", 4)):
		_regen_time = 0.0
		return
	_regen_time += delta
	if _regen_time >= 5.0:  # 데이터 이름이 "5초마다(hp_per_5s)"
		_regen_time -= 5.0
		GameState.energy = minf(GameState.energy_max, GameState.energy + float(r.get("hp_per_5s", 1)))
		hp_changed.emit(GameState.energy, GameState.energy_max)


# ---------------------------------------------------------------- 쓰러짐과 다시 시작

func _go_down() -> void:
	_down = true
	SfxCue.play(_player.get_parent(), _player.global_position, "teo_down")
	_push_left = 0.0
	if _player.targeting:
		_player.targeting.clear_target()
	went_down.emit()
	print("테오가 쓰러졌다")
	_player.queue_redraw()
	var t := create_tween()
	t.tween_interval(down_wait_s)
	t.tween_property(_fade, "color:a", 1.0, fade_s)
	t.tween_callback(_respawn)
	t.tween_interval(0.3)
	t.tween_property(_fade, "color:a", 0.0, fade_s)


## 쉼터에서 자기 (모닥불 메뉴): 어두워졌다 밝아지는 사이 HP 가득, 이 자리가 다시 시작하는 곳이 된다.
## 잠을 자면 배가 꺼진다 (player.json hunger.drain_per_rest), 기운은 가득 (배고프면 줄어든 최대치까지).
## 화면이 깜깜한 사이 시간이 넘어간다: 밤이면 다음 날 아침, 낮이면 밤 (TimeManager.rest_at_shelter, 1-12).
func sleep_at(wake_point: Vector2) -> void:
	respawn_point = wake_point
	get_tree().paused = true  # 자는 동안 세상이 멈춘다
	get_tree().set_meta("pause_hold", true)  # 메뉴를 닫은 쪽이 멈춤을 풀지 않게
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)  # 멈춘 동안에도 어두워졌다 밝아짐
	t.tween_property(_fade, "color:a", 1.0, fade_s)
	t.tween_callback(func():
		_player.global_position = wake_point
		_player.velocity = Vector2.ZERO
		GameState.hunger = maxf(0.0, GameState.hunger - float(GameData.player.get("hunger", {}).get("drain_per_rest", 20)))
		GameState.energy = GameState.energy_max
		if _player.stamina:
			_player.stamina.refill()  # 기운 가득 (배고프면 줄어든 최대치까지)
		hp_changed.emit(GameState.energy, GameState.energy_max)
		TimeManager.rest_at_shelter()
		print("쉼터에서 잤다: HP %.0f, 공복률 %.0f, 다시 시작 자리 %s" % [GameState.energy, GameState.hunger, wake_point]))
	t.tween_interval(0.5)
	t.tween_property(_fade, "color:a", 0.0, fade_s)
	t.tween_callback(func():
		get_tree().set_meta("pause_hold", false)
		DialogBox.resume_when_released(get_tree()))


func _respawn() -> void:
	_player.global_position = respawn_point
	_player.velocity = Vector2.ZERO
	GameState.energy = GameState.energy_max
	if _player.stamina:
		_player.stamina.refill()  # 기운 가득 (공복률은 그대로)
	hp_changed.emit(GameState.energy, GameState.energy_max)
	_down = false
	_invuln_left = 0.0
	respawned.emit()
	print("다시 시작: HP %.0f" % GameState.energy)
	_player.queue_redraw()


## undead.json rules.night (밤 규칙: 다시 일어나기, 성물이 아닌 갑옷·방패 절반)
func _night_rules() -> Dictionary:
	return GameData.undead_all.get("rules", {}).get("night", {})
