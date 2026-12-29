class_name PlayerSkills
extends Node
## 기술 쓰기 (Q·E·R, 또는 왼쪽 아래 기술 칸 클릭). 테오(Player)의 자식 노드 "Skills".
## 규칙 (data/player.json skills·skill_bar, docs/game_data.md "기술"): 마나 없음. 대기 시간 + 기운(vitals stamina.cost.skill)만 쓴다.
## 지금 있는 기술: 롤링 썬더 = 앞으로 구르고(PlayerDodge.roll, 끝까지 무적) → 멈춤 없이 크게 내려친다(PlayerAttack.start_skill_strike).
##   플라잉 메테오 = 앞의 적에게 달려가 뛰어올라 내려찍는다 (PlayerLeap).
##   대쉬 차징 = 방패를 앞세우고 달려 앞의 적을 모두 밀어낸다 (PlayerRush).
## 새 기술을 만들면 _perform에 한 줄씩 더한다.
## R은 야영 모닥불 3m 안에서는 장작 넣기라 기술이 나가지 않는다 (CLAUDE.md 5절)

## 대기 시간이 막 끝났다 / 대기 중인 칸을 눌렀다 (HudSkillBar가 반짝이고 흔든다)
signal cooled(id: String)
signal pressed_cooling(slot: String)

const SLOTS := ["1", "2", "3"]

var _player: Player
var _cooldown_left: Dictionary = {}   # 기술 id → 남은 초
var _strike: Dictionary = {}          # 구르기가 끝나면 내려칠 것: {"dir", "stage"}
var _last_id: String = ""             # 바로 전에 쓴 기술 (연달아 쓰면 3번에 1번만 외친다)
var _repeat: int = 0


func _ready() -> void:
	_player = get_parent() as Player
	_player.dodge.rolled_out.connect(_on_rolled_out)


func slot_id(slot: String) -> String:
	return str(GameState.skill_slots.get(slot, ""))


## 이 칸의 기술을 다시 쓸 때까지 남은 초 (0 = 쓸 수 있다)
func seconds_left(slot: String) -> float:
	return float(_cooldown_left.get(slot_id(slot), 0.0))


## 대기 시간이 얼마나 지났나: 0 = 막 썼다 → 1 = 다 됐다
func ready_ratio(slot: String) -> float:
	var left := seconds_left(slot)
	return 1.0 - left / SkillRules.cooldown(slot_id(slot)) if left > 0.0 else 1.0


func is_cooling(slot: String) -> bool:
	return seconds_left(slot) > 0.0


func _physics_process(delta: float) -> void:
	for id: String in _cooldown_left:
		var before := float(_cooldown_left[id])
		_cooldown_left[id] = maxf(0.0, before - delta)
		if before > 0.0 and float(_cooldown_left[id]) <= 0.0:
			cooled.emit(id)
	for slot: String in SLOTS:
		if Input.is_action_just_pressed("skill_" + slot):
			use(slot, _player.get_aim_direction())


## 칸을 마우스로 눌렀다: 커서가 칸 위에 있으니 커서 쪽 대신 지정한 대상 쪽(없으면 바라보던 쪽)으로
func use_by_click(slot: String) -> bool:
	var dir := Vector2.RIGHT.rotated(Player.DIRS.find(_player.facing) * PI / 4.0)
	if _player.targeting and _player.targeting.has_target():
		dir = (_player.targeting.target.global_position - _player.global_position).normalized()
	return use(slot, dir)


## 기술을 쓴다. 지금 쓸 수 없으면 false
func use(slot: String, dir: Vector2) -> bool:
	var id := slot_id(slot)
	if is_cooling(slot) and not _is_firewood_key(slot):
		pressed_cooling.emit(slot)
	if id == "" or is_cooling(slot) or not SkillRules.fits_hand(id) or not _free(slot):
		return false
	var cost: Dictionary = SkillRules.info(id).get("cost", {})
	for item: String in cost:
		if GameState.bag_count(item) < int(cost[item]):
			Toast.say(get_tree(), tr("TOAST_SKILL_NEEDS_ITEM").replace("{name}", GameData.item_name(item)))
			return false
	if not _player.stamina.try_spend("skill"):
		return false
	_cooldown_left[id] = SkillRules.cooldown(id)
	_repeat = _repeat + 1 if id == _last_id else 0
	_last_id = id
	_player.health.mark_combat()
	_perform(id, dir, SkillRules.stage(id), _repeat % 3 == 0)
	return true


## 다른 행동을 하고 있지 않은가 (구르기를 시작할 수 있는 때와 같다)
func _free(slot: String) -> bool:
	var p := _player
	if p.pose != "" or p.is_hidden() or p.combat_locked_by_sneak() or p.quick.is_using() \
			or p.health.is_down() or p.health.is_pushed() or p.dodge.is_rolling() or p.parry.is_parrying():
		return false
	if not p.attack.can_cancel():
		return false
	return not _is_firewood_key(slot)


## 모닥불 곁의 R은 장작 넣기라 기술 키가 아니다
func _is_firewood_key(slot: String) -> bool:
	return slot == "3" and NightCampFire.takes_firewood_key(get_tree(), _player.global_position)


func _perform(id: String, dir: Vector2, st: Dictionary, shout: bool) -> void:
	match id:
		"sk_rolling_thunder":
			roll_and_strike(id, dir, st, float(st.get("reach_m", 1.5)), shout)
		"sk_mega_crash":
			dash_and_crush(id, dir, st, shout)
		"sk_shield_rush":
			shield_rush(id, dir, st, shout)
		"sk_leap_strike":
			_player.leap.start(dir, st)
			SfxCue.play(_player.get_parent() as Node2D, _player.global_position, "skill_shield_rush")
			if shout:
				SpeechBubble.shout(_player, GameData.localized(SkillRules.info(id), "shout_line"), 1.0)
		"sk_snare":
			lay_snare(id, shout)


## 발밑에 덫을 놓는다. 판자 1개를 쓴다 (sk_snare.cost)
func lay_snare(id: String, shout: bool) -> void:
	for item: String in SkillRules.info(id).get("cost", {}):
		GameState.bag_take(item, int(SkillRules.info(id)["cost"][item]))
	Snare.lay(_player.get_parent(), _player.global_position)
	if shout:
		SpeechBubble.shout(_player, GameData.localized(SkillRules.info(id), "shout_line"), 0.8)


## 방패로 들이받기. 배우는 장면(BullMemory)도 이것을 쓴다
func shield_rush(id: String, dir: Vector2, st: Dictionary, shout: bool) -> void:
	_player.rush.start(dir, st)
	if shout:
		SpeechBubble.shout(_player, GameData.localized(SkillRules.info(id), "shout_line"), maxf(0.8, float(st.get("seconds", 0.5)) + 0.2))


## 굴러 파고들어 내려치기. 배우는 장면(CreekTumble)도 이것을 쓴다 (그때는 무기·대기 시간을 따지지 않는다)
func roll_and_strike(id: String, dir: Vector2, st: Dictionary, reach_m: float, shout: bool) -> void:
	var anim: Dictionary = SkillRules.info(id).get("anim", {})
	var seconds := float(anim.get("roll_loop_s", 0.24)) * float(st.get("roll_loops", 1)) + float(anim.get("roll_ends_s", 0.12))
	_player.attack.reset_combo()
	_strike = {"dir": dir, "stage": st}
	_player.dodge.roll(dir, reach_m * NoiseBus.METER, seconds)
	_player.make_noise("dodge")
	if shout:
		# 구르기 시작부터 내려친 뒤 0.2초까지, 짧아도 0.8초 (skill_calls.bubble)
		SpeechBubble.shout(_player, GameData.localized(SkillRules.info(id), "shout_line"), maxf(0.8, seconds + 0.2))


## 대쉬 크러쉬: 몸을 낮춰 미끄러지듯 파고든 뒤 크게 내려친다. 구르는 것이 아니라 무적은 없다
func dash_and_crush(id: String, dir: Vector2, st: Dictionary, shout: bool) -> void:
	var px := float(st.get("reach_m", 1.5)) * NoiseBus.METER
	var seconds := px / (float(SkillRules.info(id).get("dash_mps", 14)) * NoiseBus.METER)
	_player.attack.reset_combo()
	_strike = {"dir": dir, "stage": st}
	_player.dodge.roll(dir, px, seconds, 0.0)
	_player.make_noise("dodge")
	if shout:
		SpeechBubble.shout(_player, GameData.localized(SkillRules.info(id), "shout_line"), maxf(0.8, seconds + 0.2))


func _on_rolled_out() -> void:
	if _strike.is_empty():
		return  # 보통 구르기(Space)였다
	var s := _strike
	_strike = {}
	if not _player.health.is_down():
		_player.attack.start_skill_strike(s["dir"], float(s["stage"].get("dmg", 2.0)), float(s["stage"].get("ring_m", 0.0)))
