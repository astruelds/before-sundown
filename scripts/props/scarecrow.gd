@tool
class_name Scarecrow
extends HitBody
## 연습용 허수아비. 맞는 동작은 HitBody(scripts/combat/hit_body.gd)가 하고, 여기서는
## ① 쓰러지면 잠시 뒤 다시 서기 ② 밀려난 뒤 제자리로 돌아가기 ③ 그림만 한다.

## 쓰러진 뒤 다시 서기까지 (초)
@export var revive_time: float = 2.0
## 밀려난 뒤 잠시 있다가 제자리로 천천히 돌아간다 (연습하기 편하게)
@export var return_home: bool = true
@export var return_speed: float = 60.0

var _idle_time: float = 0.0
var _home: Vector2

const POLE := Color(0.42, 0.3, 0.18)
const STRAW := Color(0.85, 0.72, 0.38)
const CLOTH := Color(0.55, 0.35, 0.3)
const OUTLINE := Color(0.16, 0.12, 0.09)


func _ready() -> void:
	super._ready()
	_home = global_position


func _on_hit(_info: Dictionary) -> void:
	_idle_time = 0.0


func _act(delta: float) -> void:
	_idle_time += delta
	if return_home and _idle_time > 1.0 and global_position.distance_to(_home) > 1.0:
		move_and_collide((_home - global_position).limit_length(return_speed * delta))


func _on_dead_process(_delta: float) -> void:
	if _state_time >= revive_time:
		revive()
		_idle_time = 0.0


func _draw_shape(white: float, dark: float) -> void:
	var pole := POLE.darkened(dark).lerp(Color.WHITE, white)
	var straw := STRAW.darkened(dark).lerp(Color.WHITE, white)
	var cloth := CLOTH.darkened(dark).lerp(Color.WHITE, white)
	draw_rect(Rect2(-3, -52, 6, 52), pole)                 # 기둥
	draw_rect(Rect2(-22, -44, 44, 5), pole)                # 팔 막대
	draw_rect(Rect2(-12, -42, 24, 22), cloth)              # 옷
	draw_rect(Rect2(-12, -42, 24, 22), OUTLINE, false, 1.0)
	draw_circle(Vector2(0, -54), 9, straw)                 # 짚 머리
	draw_arc(Vector2(0, -54), 9, 0, TAU, 20, OUTLINE, 1.0)
