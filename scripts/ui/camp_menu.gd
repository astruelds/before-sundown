class_name CampMenu
extends Control
## 쉼터 모닥불 메뉴 (모닥불 앞 G). docs/game_data.md 13-6, data/player.json shelter_menu.
## 세 가지: 이야기 나누기 · 자기 · 불러오기. 시제품(1-10b)에서는 **자기만** 되고, 나머지 둘은 회색(저장을 만들 때 연다).
## 마우스 클릭 또는 W/S(위아래)로 고르고 G·Enter·Space로 정한다. Esc = 닫기. 열려 있는 동안 게임은 멈춘다.

signal chosen(item: String)   # "talk" / "sleep" / "load"

const GROUP := "camp_menu"
const DIR := "res://assets/ui/dialog/"

## 지금 되는 메뉴 (나머지는 회색). 저장을 만들면 talk·load를 넣는다
@export var enabled_items: Array[String] = ["sleep"]
@export var ui_scale: float = 3.0
@export var font_size: int = 36
@export var item_height: float = 64.0
@export var width: float = 760.0

var _items: Array = []          # player.json shelter_menu.items 순서
var _buttons: Array[Button] = []
var _custom: Array[Dictionary] = []   # open_items로 연 메뉴 (비어 있으면 쉼터 메뉴)
var _panel: NinePatchRect
var _title: Label
var _selected: int = 0
var _opened_frame: int = -1
var _on_choose: Callable


static func find(tree: SceneTree) -> CampMenu:
	return tree.get_first_node_in_group(GROUP) as CampMenu


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_items = GameData.player.get("shelter_menu", {}).get("items", ["talk", "sleep", "load"])

	_panel = NinePatchRect.new()
	_panel.texture = load(DIR + "text_box.png")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_panel.set_patch_margin(side, 9)
	_panel.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	_panel.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
	_panel.scale = Vector2(ui_scale, ui_scale)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	_title = Label.new()
	_title.text = "CAMP_TITLE"   # Label은 글자를 번역 키로 보고 저절로 tr() 한다
	_title.add_theme_font_size_override("font_size", font_size)
	_title.add_theme_color_override("font_color", Color(0.95, 0.82, 0.5))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)

	_make_buttons()
	UiSfx.watch(self)


func _make_buttons() -> void:
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	for i in _items.size():
		var b := Button.new()
		b.text = "CAMP_" + str(_items[i]).to_upper()   # CAMP_TALK / CAMP_SLEEP / CAMP_LOAD
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", font_size)
		b.add_theme_color_override("font_color", Color(1, 0.96, 0.9))
		b.add_theme_color_override("font_hover_color", Color(1, 0.88, 0.5))
		b.add_theme_color_override("font_disabled_color", Color(0.5, 0.5, 0.55))
		b.disabled = not (str(_items[i]) in enabled_items)
		if b.disabled:
			b.tooltip_text = "CAMP_LATER"
		b.pressed.connect(_choose.bind(i))
		b.mouse_entered.connect(func(): if not b.disabled: _select(i))
		add_child(b)
		_buttons.append(b)


func is_open() -> bool:
	return visible


## 다른 메뉴로 열기 (야영 모닥불): items = [{"id", "text"(이미 번역한 글자), "on"(지금 되나)}]
func open_items(items: Array[Dictionary], on_choose: Callable) -> void:
	_custom = items
	_items = items.map(func(e: Dictionary) -> String: return e["id"])
	_make_buttons()
	for i in items.size():
		_buttons[i].disabled = not bool(items[i].get("on", true))
		_buttons[i].auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_buttons[i].tooltip_text = ""
	_show(on_choose)


func open(on_choose: Callable) -> void:
	if not _custom.is_empty():
		_custom = []
		_items = GameData.player.get("shelter_menu", {}).get("items", ["talk", "sleep", "load"])
		_make_buttons()
	_show(on_choose)


func _show(on_choose: Callable) -> void:
	_on_choose = on_choose
	_opened_frame = Engine.get_process_frames()
	visible = true
	get_tree().paused = true
	# 자기: 밤이면 "자기 (아침까지)", 낮이면 "밤까지 쉬기" (player.json time.shelter_rest_options)
	for i in _items.size():
		if str(_items[i]) == "sleep" and _custom.is_empty():
			_buttons[i].text = "CAMP_SLEEP" if GameState.is_night else "CAMP_SLEEP_UNTIL_NIGHT"
	_layout()
	# 처음 고른 칸 = 되는 것 중 첫째 (자기)
	for i in _buttons.size():
		if not _buttons[i].disabled:
			_select(i)
			break


func _layout() -> void:
	var view := get_viewport_rect().size
	var h := 96.0 + item_height * _buttons.size() + 32.0
	var top_left := Vector2((view.x - width) / 2.0, (view.y - h) / 2.0)
	_panel.position = top_left
	_panel.size = Vector2(width, h) / ui_scale
	_title.position = top_left + Vector2(0, 24)
	_title.size = Vector2(width, 48)
	for i in _buttons.size():
		_buttons[i].position = top_left + Vector2(48, 96 + item_height * i)
		_buttons[i].size = Vector2(width - 96, item_height)


func _select(i: int) -> void:
	if i != _selected and Engine.get_process_frames() != _opened_frame:
		UiSfx.play("menu_move")
	_selected = i
	for j in _buttons.size():
		var b := _buttons[j]
		var mark := "▶ " if j == i else "   "
		b.text = mark + (str(_custom[j]["text"]) if not _custom.is_empty() else tr("CAMP_" + str(_items[j]).to_upper()))
		if b.disabled and _custom.is_empty():
			b.text += "  " + tr("CAMP_LATER")


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == _opened_frame:
		return
	if Input.is_action_just_pressed("cancel"):
		_close()
	elif Input.is_action_just_pressed("move_down"):
		_step(1)
	elif Input.is_action_just_pressed("move_up"):
		_step(-1)
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("dodge") \
			or Input.is_action_just_pressed("ui_accept"):
		if not _buttons[_selected].disabled:
			_buttons[_selected].pressed.emit()  # 마우스로 누른 것과 같게 (누르는 소리도)


func _step(d: int) -> void:
	var i := _selected
	for _n in _buttons.size():
		i = wrapi(i + d, 0, _buttons.size())
		if not _buttons[i].disabled:
			_select(i)
			return


func _choose(i: int) -> void:
	if _buttons[i].disabled:
		return
	var item := str(_items[i])
	_close()
	chosen.emit(item)
	if _on_choose.is_valid():
		_on_choose.call(item)


func _close() -> void:
	visible = false
	DialogBox.resume_when_released(get_tree())  # 닫은 키를 뗀 뒤 게임을 다시 움직인다
