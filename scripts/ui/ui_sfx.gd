class_name UiSfx
extends Node
## 메뉴 소리 한곳 (2026-12-28). Settings가 켜질 때 자식으로 하나 만든다 (장면이 바뀌어도 남아 있다).
## - 화면의 모든 버튼: 누르면 menu_click. 버튼이 새로 생길 때마다 저절로 잇는다 (한 군데씩 붙이지 않아도 됨)
## - 창: _ready에서 UiSfx.watch(self) 한 줄이면 보일 때 menu_open, 숨을 때 menu_close
## - 그 밖의 소리: UiSfx.play("menu_move")
## 게임이 멈춰 있어도(창이 떠 있을 때) 소리가 난다.

static var _me: UiSfx


func _init() -> void:
	name = "UiSfx"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_me = self


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
	var b := n as BaseButton
	if b and not b.pressed.is_connected(_click):
		b.pressed.connect(_click)


func _click() -> void:
	play("menu_click")


static func play(cue: String) -> void:
	if is_instance_valid(_me):
		SfxCue.play_flat(_me, cue)


## 메뉴·대화 소리가 매달리는 곳 (게임이 멈춰도 소리가 난다)
static func host() -> Node:
	return _me


static func watch(window: Control, open_cue: String = "menu_open", close_cue: String = "menu_close") -> void:
	var on_change := func() -> void:
		if window.is_inside_tree():
			play(open_cue if window.visible else close_cue)
	window.visibility_changed.connect.call_deferred(on_change)  # _ready에서 처음 숨길 때는 소리가 안 나게 조금 뒤에 잇는다
