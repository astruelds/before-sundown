class_name PlayerPoison
extends Node
## 테오의 중독 (player.json poison). 테오(Player)의 자식 노드 "Poison" (Player._ready에서 만든다).
## 걸린 동안 매초 최대 HP의 1.5%씩 저절로 준다. 다시 맞으면 시간이 처음부터(겹치지 않음), 중독만으로는 HP 1에서 멈춘다.
## 시간이 지나면 저절로 낫고, 해독 포션을 마시면 바로 낫고 60초 동안 걸리지 않는다. HUD는 is_poisoned()를 보고 HP 줄을 보라로 그린다.

var _left: float = 0.0
var _immune: float = 0.0
var _tick: float = 0.0
var _player: Player


func _ready() -> void:
	_player = get_parent() as Player
	OverHead.attach(_player, _draw_bubbles)


func _rule() -> Dictionary:
	return GameData.player.get("poison", {})


static func color() -> Color:
	return Color(str(GameData.player.get("poison", {}).get("color", "#9a5cc8")))


func is_poisoned() -> bool:
	return _left > 0.0


## 독에 걸린다. seconds를 안 적으면 poison.duration_s (보스의 독은 4초)
func infect(seconds: float = 0.0) -> void:
	if _immune > 0.0 or _player.health.is_down():
		return
	if _left <= 0.0:
		_tick = 1.0
		if not GameState.flags.get("told_poison", false):
			GameState.flags["told_poison"] = true
			SpeechBubble.say(_player, "bark_first_poisoned")
	_left = maxf(_left, seconds if seconds > 0.0 else float(_rule().get("duration_s", 12)))


func cure(immune_s: float = 0.0) -> void:
	_left = 0.0
	_immune = maxf(_immune, immune_s)


func _physics_process(delta: float) -> void:
	_immune = maxf(0.0, _immune - delta)
	if _left <= 0.0:
		return
	if _player.health.is_down():
		_left = 0.0
		return
	_left -= delta
	_tick -= delta
	if _tick <= 0.0:
		_tick += 1.0
		var lost := minf(GameState.energy_max * float(_rule().get("hp_pct_per_s", 0.015)), maxf(0.0, GameState.energy - 1.0))
		GameState.energy -= lost
		_player.health.hp_changed.emit(GameState.energy, GameState.energy_max)
		PoisonNumber.pop(_player, lost)


## 머리 위로 올라오는 작은 보라 거품
func _draw_bubbles(c: CanvasItem) -> void:
	if _left <= 0.0:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for i in 3:
		var k := fmod(t * 0.8 + i * 0.34, 1.0)
		c.draw_circle(Vector2(-10 + i * 10 + sin(t * 3.0 + i) * 2.0, -66 - 18.0 * k), 4.0 - 2.0 * k, Color(color(), 1.0 - k * 0.7))
