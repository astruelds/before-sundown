@tool
class_name Scarecrow
extends StaticBody2D
## 연습용 허수아비. 공격 시험용 (망자가 생기기 전까지).
## 맞으면 몸이 하얗게 번쩍. HP가 0이 되면 쓰러졌다가 잠시 뒤 다시 선다 (계속 연습할 수 있게).
## 원점 = 발밑 가운데. 자식 Hurtbox(맞는 원)가 몸통 가운데에 있다.

@export var max_hp: float = 30.0
## 흰 번쩍 시간 (초). hit_feel normal flash_ms(60ms)와 같게. 1-4c에서 data로 바꾼다.
@export var flash_time: float = 0.06
## 쓰러진 뒤 다시 서기까지 (초)
@export var revive_time: float = 2.0
## 머리 위 HP 막대 (시험용)
@export var show_hp_bar: bool = true

var hp: float = 30.0
var _flash_left: float = 0.0
var _down: bool = false
var _down_left: float = 0.0

const POLE := Color(0.42, 0.3, 0.18)
const STRAW := Color(0.85, 0.72, 0.38)
const CLOTH := Color(0.55, 0.35, 0.3)
const OUTLINE := Color(0.16, 0.12, 0.09)


func _ready() -> void:
	hp = max_hp
	if Engine.is_editor_hint():
		return
	var hb := get_node_or_null("Hurtbox") as Hurtbox
	if hb:
		hb.hit_taken.connect(_on_hit_taken)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _flash_left > 0.0:
		_flash_left -= delta
		queue_redraw()
	if _down:
		_down_left -= delta
		if _down_left <= 0.0:
			_down = false
			hp = max_hp
			queue_redraw()


func _on_hit_taken(info: Dictionary) -> void:
	if _down:
		return
	hp = max(0.0, hp - float(info.get("damage", 0.0)))
	_flash_left = flash_time
	if hp <= 0.0:
		_down = true
		_down_left = revive_time
	queue_redraw()


func _draw() -> void:
	var white := _flash_left > 0.0
	if _down:
		# 쓰러짐: 옆으로 누운 막대 + 짚 더미
		draw_rect(Rect2(-30, -8, 60, 8), POLE.darkened(0.3))
		draw_circle(Vector2(26, -8), 9, STRAW.darkened(0.3))
		return
	var pole := Color.WHITE if white else POLE
	var straw := Color.WHITE if white else STRAW
	var cloth := Color.WHITE if white else CLOTH
	draw_rect(Rect2(-3, -52, 6, 52), pole)                 # 기둥
	draw_rect(Rect2(-22, -44, 44, 5), pole)                # 팔 막대
	draw_rect(Rect2(-12, -42, 24, 22), cloth)              # 옷
	draw_rect(Rect2(-12, -42, 24, 22), OUTLINE, false, 1.0)
	draw_circle(Vector2(0, -54), 9, straw)                 # 짚 머리
	draw_arc(Vector2(0, -54), 9, 0, TAU, 20, OUTLINE, 1.0)
	if show_hp_bar and not Engine.is_editor_hint():
		var w := 36.0
		draw_rect(Rect2(-w / 2, -72, w, 4), Color(0.1, 0.1, 0.1, 0.8))
		draw_rect(Rect2(-w / 2, -72, w * hp / max_hp, 4), Color(0.85, 0.2, 0.2))
