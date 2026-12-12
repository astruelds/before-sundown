class_name Hurtbox
extends Area2D
## 맞는 범위 (원 하나). 이 노드를 자식으로 가진 것(허수아비, 망자, 테오)은 공격에 맞을 수 있다.
## 공격하는 쪽은 "hurtbox" 무리(group)에 든 것들을 훑어 원이 공격 띠에 걸치는지 계산한다.
## 맞으면 hit_taken 시그널로 주인에게 알린다. 주인이 피해·번쩍·쓰러짐을 처리한다.

## 맞았다. info = {"damage": 피해, "dir": 맞은 방향(길이 1), "from": 때린 곳, "step": 몇 타, "attacker": 때린 노드}
signal hit_taken(info: Dictionary)

## 맞는 원의 반지름 (픽셀). 몸통 굵기쯤.
@export var radius: float = 16.0:
	set(v):
		radius = v
		if _shape:
			_shape.radius = v

var _shape: CircleShape2D


func _ready() -> void:
	add_to_group("hurtbox")
	collision_layer = 1 << 4  # 5번 층 = hurtbox
	collision_mask = 0
	monitoring = false        # 지금은 계산으로만 판정 (부딪힘 감지는 쓰지 않음)
	var cs := CollisionShape2D.new()
	_shape = CircleShape2D.new()
	_shape.radius = radius
	cs.shape = _shape
	add_child(cs)


## 원의 가운데 (맵 위치)
func get_center() -> Vector2:
	return global_position


func take_hit(info: Dictionary) -> void:
	hit_taken.emit(info)
