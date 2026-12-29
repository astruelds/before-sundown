@tool
class_name OilBrazier
extends Interactable
## 기름 관에 불을 넣는 돌 화로. G = 켜기. 그러면 같은 이름의 관(pipe)에 이어진 횃불이 가까운 것부터 하나씩 켜진다.
## 한 번 켜면 꺼지지 않는다 (GameState.flags "oil_<관 이름>").

signal lit_up

@export var pipe: String = "main"
@export var spread_s: float = 1.6      # 마지막 횃불까지 걸리는 시간

var burning: bool = false


func _init() -> void:
	kind = "gear"
	label_key = "PROMPT_LIGHT_BRAZIER"
	prompt_offset = Vector2(0, -54)


static func is_on(pipe_name: String) -> bool:
	return GameState.flags.get("oil_" + pipe_name, false)


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	if is_on(pipe):
		burning = true
		enabled = false
		light_pipe.call_deferred(get_tree(), pipe, global_position, 0.0)


func _on_interact(_player: Player) -> void:
	enabled = false
	burning = true
	SfxCue.play(get_parent(), global_position, "oil_torch")
	light_pipe(get_tree(), pipe, global_position, spread_s)
	lit_up.emit()


## 관에 불이 들어간다: from에서 가까운 횃불부터 over_s초에 걸쳐 하나씩. over_s = 0이면 조용히 한꺼번에
static func light_pipe(tree: SceneTree, pipe_name: String, from: Vector2, over_s: float) -> void:
	GameState.flags["oil_" + pipe_name] = true
	var torches := tree.get_nodes_in_group("oil_torch").filter(func(t: OilTorch) -> bool: return t.pipe == pipe_name and not t.burning)
	torches.sort_custom(func(a: OilTorch, b: OilTorch) -> bool: return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
	for i in torches.size():
		if over_s > 0.0:
			torches[i].create_tween().tween_callback(torches[i].light_up).set_delay(over_s * (i + 1) / torches.size())
		else:
			torches[i].light_up(true)


func _process(_delta: float) -> void:
	if burning:
		queue_redraw()


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-16, -26), Vector2(16, -26), Vector2(9, -12), Vector2(-9, -12)]), Color(0.42, 0.38, 0.35))
	draw_rect(Rect2(-5, -12, 10, 12), Color(0.36, 0.32, 0.3))
	draw_line(Vector2(-16, -26), Vector2(16, -26), Color(0.62, 0.57, 0.5), 3.0)
	if burning:
		var sway := sin(Time.get_ticks_msec() / 120.0) * 3.0
		draw_colored_polygon(PackedVector2Array([Vector2(-12, -27), Vector2(sway, -58), Vector2(12, -27)]), Color(1.0, 0.5, 0.15))
		draw_colored_polygon(PackedVector2Array([Vector2(-6, -27), Vector2(sway * 0.6, -45), Vector2(6, -27)]), Color(1.0, 0.88, 0.5))
