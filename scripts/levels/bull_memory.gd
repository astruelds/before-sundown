class_name BullMemory
extends Node2D
## 5장 끝 — 기술 "대쉬 차징"이 태어나는 짧은 장면 (player.json sk_shield_rush.invent, docs/story.md "기술은 테오가 만든다").
## 길가에 망자 하나가 남아 있다. 다가가면 테오가 어릴 때 황소에게 받혀 날아간 일을 떠올리고, 그 소처럼 들이받는다.
## 위치 = 망자가 서 있는 자리. 장면 전에는 이 망자가 쓰러지지 않는다.

signal finished

const SKILL := "sk_shield_rush"

## 이만큼 다가오면 시작한다 (미터, 시험값)
@export var trigger_m: float = 4.0

var world: Node2D
var player: Player
var _undead: Brawler
var _started: bool = false


func _ready() -> void:
	_undead = Brawler.create("undead", "veil_digger", global_position, Color(0.5, 0.44, 0.34))
	_undead.hold = true
	_undead.unbeatable = true
	_undead.own_hp = 1.0
	world.add_child(_undead)


func _physics_process(_delta: float) -> void:
	if _started or player.global_position.distance_to(global_position) > trigger_m * NoiseBus.METER:
		return
	if player.pose != "" or player.is_hidden() or player.dodge.is_rolling() or not player.attack.can_cancel() \
			or player.health.is_down() or player.quick.is_using():
		return
	_started = true
	DialogBox.play(get_tree(), "ch5_bull_memory", _rush)


func _rush() -> void:
	_undead.unbeatable = false
	var to := _undead.global_position - player.global_position
	var st := SkillRules.stage(SKILL).duplicate()
	st["reach_m"] = maxf(1.0, to.length() / NoiseBus.METER + 0.5)  # 어디서 시작해도 반드시 닿는다
	st["half_width_m"] = 1.5
	player.skills.shield_rush(SKILL, to.normalized(), st, true)
	await get_tree().create_timer(1.6, false).timeout
	SpeechBubble.clear(player)
	GameState.learn_skill(SKILL)
	var slot: Variant = GameState.skill_slots.find_key(SKILL)
	Toast.say(get_tree(), tr("TOAST_NEW_SKILL").replace("{name}", SkillRules.title(SKILL)) \
		.replace("{key}", PlayerInteract.key_text("skill_" + str(slot)) if slot else "-"))
	if not SkillRules.fits_hand(SKILL):
		Toast.say(get_tree(), SkillRules.wrong_gear_text(SKILL))
	finished.emit()
