@tool
class_name ArmoryRelic
extends Interactable
## 고대 무기고의 돌 받침 (장식, 임시 그림): 삭은 청동 무기에 손대면 푸석하게 부서져 가루만 남는다. 얻는 것은 없다.

@export_enum("sword", "axe", "mace") var look: String = "sword":
	set(v): look = v; queue_redraw()
## 부서져 내리는 시간 (초, 시험값)
@export var crumble_s: float = 0.7

var _broken: float = 0.0   # 0 = 그대로, 1 = 가루


func _init() -> void:
	kind = "gear"
	label_key = "PROMPT_LOOK"
	prompt_offset = Vector2(0, -70)


func _flag() -> String:
	return "ch5_relic_" + look


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint() and GameState.flags.get(_flag(), false):
		enabled = false
		_broken = 1.0


func _on_interact(player: Player) -> void:
	enabled = false
	GameState.flags[_flag()] = true
	create_tween().tween_method(func(v: float):
		_broken = v
		queue_redraw(), 0.0, 1.0, crumble_s)
	SpeechBubble.say(player, "bark_bronze_crumble")


func _draw() -> void:
	draw_rect(Rect2(-24, -22, 48, 22), Color(0.4, 0.36, 0.33))
	draw_rect(Rect2(-24, -30, 48, 10), Color(0.52, 0.47, 0.43))
	draw_rect(Rect2(-24, -30, 48, 30), Color(0.13, 0.11, 0.1), false, 2.0)
	var bronze := Color(0.5, 0.52, 0.4)   # 푸른 녹이 슨 청동
	# 받침 위에 쌓인 가루
	for i in 14:
		if _broken * 14.0 > i:
			draw_circle(Vector2(-19 + i * 2.9, -31 - (i * 7) % 4), 2.0, bronze.darkened(0.1 * (i % 3)))
	if _broken >= 1.0:
		return
	var wood := Color(0.36, 0.3, 0.24)
	var c := Vector2(0, -38 + 6.0 * _broken)
	var b := Color(bronze, 1.0 - _broken)
	var wd := Color(wood, 1.0 - _broken)
	if look == "sword":
		draw_line(c + Vector2(-20, 6), c + Vector2(-10, 3), wd, 5.0)
		draw_line(c + Vector2(-10, 3), c + Vector2(22, -7), b, 6.0)
		draw_line(c + Vector2(-12, -4), c + Vector2(-8, 10), b, 4.0)
	else:
		draw_line(c + Vector2(-20, 6), c + Vector2(18, -6), wd, 5.0)
		var head := Vector2(12, 20) if look == "axe" else Vector2(18, 16)
		draw_rect(Rect2(c + Vector2(14, -6) - head / 2, head), b)
