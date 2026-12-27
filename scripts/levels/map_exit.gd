@tool
class_name MapExit
extends Node2D
## 맵의 출구: 테오가 이 네모 안으로 걸어 들어오면 화면이 어두워지고 다음 맵의 정해진 입구로 간다 (SceneRouter).
## 다음 맵은 시작할 때 SceneRouter.last_entrance를 보고 테오를 세운 뒤 MapExit.arrive(self)로 화면을 밝힌다.

## 네모 크기 (픽셀). 이 노드의 위치 = 네모 가운데
@export var size: Vector2 = Vector2(48, 128):
	set(v): size = v; queue_redraw()
@export_file("*.tscn") var to_scene: String = ""
## 다음 맵의 입구 이름
@export var entrance: String = ""

var _leaving: bool = false


## 새 맵에 들어왔다: 까만 화면에서 밝아진다
static func arrive(level: Node) -> void:
	var fade := ScreenFade.new()
	level.add_child(fade)
	fade.cover()
	await fade.to(0.0)
	fade.queue_free()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _leaving:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.pose != "" or (p.health and p.health.is_down()) \
			or not Rect2(global_position - size / 2.0, size).has_point(p.global_position):
		return
	_leaving = true
	leave(self, to_scene, entrance)


## 맵을 떠난다: 어두워지는 동안 세상을 멈춰 움직이지도 맞지도 않게 하고, 다음 맵을 연다 (문을 G로 여는 곳에서도 쓴다)
static func leave(from: Node, scene: String, to_entrance: String) -> void:
	var tree := from.get_tree()
	if tree.paused:
		return
	tree.paused = true
	var fade := ScreenFade.new()
	fade.process_mode = Node.PROCESS_MODE_ALWAYS
	from.add_child(fade)
	await fade.to(1.0)
	tree.paused = false
	SceneRouter.go_to(scene, to_entrance)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-size / 2.0, size), Color(0.3, 0.7, 1.0, 0.35))
