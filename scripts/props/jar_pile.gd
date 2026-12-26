class_name JarPile
extends Interactable
## 지붕 위에 남은 항아리 (4장 다섯 번째 목표). G를 누를 때마다 하나씩, 작전에서 정한 쪽(target)으로 던진다.
## 깨지면 큰 소리(noise_m)가 나서 망자가 그쪽으로 간다. 켜는 것(active)과 target은 미션이 정한다.

signal broke(left: int)

@export var count: int = 3
## 항아리가 날아가는 시간 (초)
@export var flight_s: float = 0.8

var target: Vector2 = Vector2.ZERO
var noise_m: float = 28.0
## 미션이 켠다 (지붕 2의 약탈자를 다 재운 뒤)
var active: bool = false
var _fly: float = -1.0


func _init() -> void:
	kind = "gear"
	label_key = "PROMPT_THROW_JAR"
	prompt_offset = Vector2(0, -50)


func _ready() -> void:
	super._ready()
	z_index = 1  # 지붕보다 위에 그린다
	enabled = false


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	enabled = active and count > 0 and _fly < 0.0 and p != null and p.is_elevated()
	if _fly < 0.0:
		return
	_fly += delta / flight_s
	queue_redraw()
	if _fly >= 1.0:
		_fly = -1.0
		NoiseBus.make_noise(target, noise_m)
		broke.emit(count)


func _on_interact(_player: Player) -> void:
	if _fly >= 0.0 or count <= 0:
		return
	count -= 1
	_fly = 0.0
	queue_redraw()


func _draw() -> void:
	for i in count:
		_jar(Vector2(-14 + i * 14, -2 + (i % 2) * 4))
	if _fly >= 0.0:
		_jar((target - global_position) * _fly + Vector2(0, -sin(_fly * PI) * 90.0))


func _jar(at: Vector2) -> void:
	draw_circle(at + Vector2(0, -8), 8, Color(0.2, 0.12, 0.08))
	draw_circle(at + Vector2(0, -8), 7, Color(0.7, 0.42, 0.28))
	draw_rect(Rect2(at + Vector2(-4, -19), Vector2(8, 5)), Color(0.6, 0.35, 0.22))
