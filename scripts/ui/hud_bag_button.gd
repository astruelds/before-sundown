class_name HudBagButton
extends Control
## 화면 오른쪽 위 가방 버튼 (시간 표시 왼쪽). 누르면 가방 창이 열린다 (Tab과 같음).
## - 그림은 지금 쓰는 가방 (player.json bags[].icon), 아래에 쓴 칸 / 전체 칸
## - 빈 칸이 2칸 이하면 노란색, 다 차면 빨갛게 깜빡인다 (bag.slot_system.warn_free_slots)
## - 다 차는 순간 "가방이 가득 차 무거워졌다"를 한 번 알린다
## 새 물건 표시(NEW)는 아직 없다.

@export var button_px: float = 63.0
## 시간 표시에서 띄우는 거리
@export var gap: float = 12.0
@export var top: float = 24.0
@export var blink_hz: float = 2.0

var _was_full: bool = false
var _hover: bool = false
var _icons: Dictionary = {}     # 경로 → 그림 (그리는 동안 붙잡아 둔다. 놓으면 하얀 네모가 된다)


## 칸 수 글자의 색 (가방 창 제목 옆에서도 쓴다)
static func fill_color() -> Color:
	if GameState.bag_full():
		return Color(1.0, 0.4, 0.35)
	var warn := int(GameData.player.get("bag", {}).get("slot_system", {}).get("warn_free_slots", 2))
	return Color(1.0, 0.86, 0.35) if GameState.bag_free() <= warn else Color(1, 0.95, 0.8)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(button_px, button_px + 22)
	var time := get_parent().get_node_or_null("Time") as Control
	var right := time.position.x if time else get_viewport_rect().size.x - 24.0
	position = Vector2(right - gap - button_px, top)
	mouse_entered.connect(func(): _hover = true)
	mouse_exited.connect(func(): _hover = false)
	_was_full = GameState.bag_full()


func _process(_delta: float) -> void:
	var full := GameState.bag_full()
	if full and not _was_full:
		Toast.say(get_tree(), tr("TOAST_BAG_HEAVY"))
	_was_full = full
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var w := BagWindow.find(get_tree())
		if w and not get_tree().paused:
			w.open()
		accept_event()


func _get_tooltip(_at: Vector2) -> String:
	return "%s [%s]" % [GameData.localized(GameState.bag_info(), "name"), PlayerInteract.key_text("open_bag")]


func _draw() -> void:
	var path := "res://" + str(GameState.bag_info().get("icon", ""))
	if _hover:
		path = path.replace("_normal", "_hover")
	if not _icons.has(path):
		_icons[path] = load(path) if ResourceLoader.exists(path) else null
	var tex: Texture2D = _icons[path]
	if tex:
		draw_texture_rect(tex, Rect2(0, 0, button_px, button_px), false)
	var col := fill_color()
	if GameState.bag_full():
		col.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 1000.0 * TAU * blink_hz)
	var font := ThemeDB.fallback_font
	var txt := "%d/%d" % [GameState.bag.size(), GameState.bag_slots()]
	var at := Vector2((button_px - font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x) / 2.0, button_px + 17)
	draw_string_outline(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, 0.85))
	draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)
