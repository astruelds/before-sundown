class_name CreekTumble
extends Node2D
## 4장 끝, 개울 둑 — 기술 "롤링 썬더"가 태어나는 짧은 장면 (player.json sk_rolling_thunder.invent, docs/story.md "기술은 테오가 만든다").
## 개울가에 망자 하나가 서 있다. 테오가 다가가면 둑에서 미끄러져 구르다가 망자를 덮치고, 그 자리에서 기술을 만든다.
## 장면 전에는 이 망자가 쓰러지지 않는다 (먼저 돌을 던져도 장면이 남아 있게).

signal finished

const SKILL := "sk_rolling_thunder"

## 이만큼 다가오면 미끄러진다 (미터, 시험값)
@export var trigger_m: float = 4.0
## 망자 앞 이만큼에서 구르기가 끝난다 (미터)
@export var stop_m: float = 1.0

var world: Node2D
var player: Player
var _undead: Brawler
var _started: bool = false


func _ready() -> void:
	_undead = Brawler.create("undead", "veil_drowned", global_position, Color(0.36, 0.5, 0.6))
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
	_tumble()


func _tumble() -> void:
	_undead.unbeatable = false
	SpeechBubble.say(player, "bark_creek_slip")
	var to := _undead.global_position - player.global_position
	var st: Dictionary = (SkillRules.info(SKILL).get("stages", [{}])[0] as Dictionary).duplicate()
	st["ring_m"] = 2.5  # 이야기 장면: 어디로 미끄러져도 반드시 맞는다
	player.skills.roll_and_strike(SKILL, to.normalized(), st, maxf(0.5, to.length() / NoiseBus.METER - stop_m), false)
	await get_tree().create_timer(1.6, false).timeout
	SpeechBubble.clear(player)
	DialogBox.play(get_tree(), "ch4_rolling_thunder", func():
		GameState.learn_skill(SKILL)
		var key := PlayerInteract.key_text("skill_" + str(GameState.skill_slots.find_key(SKILL)))
		Toast.say(get_tree(), tr("TOAST_NEW_SKILL").replace("{name}", SkillRules.title(SKILL)).replace("{key}", key))
		if not SkillRules.fits_hand(SKILL):
			Toast.say(get_tree(), SkillRules.wrong_gear_text(SKILL))
		finished.emit())
