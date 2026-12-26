class_name BagWindow
extends Control
## 가방 창 (Tab). 지금은 탭 두 개: "물건"(가방에 든 것 이름과 개수) · "읽을거리"(편지·일지, 누르면 다시 읽는다).
## 칸 그림·끌어다 놓기·무거움은 가방 단계(roadmap 2-4)에서 이 창에 붙인다.
## 열려 있는 동안 게임은 멈춘다. [Tab·Esc] = 닫기, [A·D] = 탭 바꾸기.
## 읽을거리는 칸을 차지하지 않고 버리거나 팔 수 없다 (data/readables.json rules).

const GROUP := "bag_window"
const TABS := ["items", "read"]

@export var window_size: Vector2 = Vector2(900, 720)
@export var font_size: int = 28

var tab: String = "items"
var _panel: Panel
var _tab_buttons: Dictionary = {}
var _list: VBoxContainer
var _scroll: ScrollContainer
var _opened_frame: int = -1


static func find(tree: SceneTree) -> BagWindow:
	return tree.get_first_node_in_group(GROUP) as BagWindow


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group("pause_window")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_panel = Panel.new()
	var box := StyleBoxFlat.new()  # UI 공통 모양: 짙은 남색 + 얇은 금빛 테두리
	box.bg_color = Color8(20, 24, 44, 240)
	box.border_color = Color(0.88, 0.75, 0.44)
	box.set_border_width_all(3)
	_panel.add_theme_stylebox_override("panel", box)
	_panel.size = window_size
	add_child(_panel)
	var title := Label.new()
	title.text = "BAG_TITLE"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.95, 0.82, 0.5))
	title.position = Vector2(40, 24)
	_panel.add_child(title)
	for i in TABS.size():
		var b := Button.new()
		b.text = "BAG_TAB_ITEMS" if TABS[i] == "items" else "BAG_TAB_READ"
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", font_size)
		b.position = Vector2(40 + 190 * i, 88)
		b.size = Vector2(180, 52)
		b.pressed.connect(show_tab.bind(TABS[i]))
		_panel.add_child(b)
		_tab_buttons[TABS[i]] = b
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(40, 160)
	_scroll.size = window_size - Vector2(80, 230)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)
	var hint := Label.new()
	hint.name = "Hint"
	hint.add_theme_font_size_override("font_size", 20)
	hint.modulate.a = 0.7
	hint.position = Vector2(40, window_size.y - 50)
	_panel.add_child(hint)


func is_open() -> bool:
	return visible


func open(which: String = "") -> void:
	if which != "":
		tab = which
	_opened_frame = Engine.get_process_frames()
	_panel.position = ((get_viewport_rect().size - window_size) / 2.0).round()
	(_panel.get_node("Hint") as Label).text = "[%s] %s" % [PlayerInteract.key_text("open_bag"), tr("BAG_CLOSE_HINT")]
	visible = true
	get_tree().paused = true
	show_tab(tab)


func show_tab(which: String) -> void:
	tab = which
	for t: String in _tab_buttons:
		(_tab_buttons[t] as Button).button_pressed = t == tab
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if tab == "read":
		for id: String in GameState.readables:
			var b := Button.new()
			b.name = "Read_" + id
			b.text = GameData.localized(GameData.get_readable(id), "title")
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size.y = 56
			b.add_theme_font_size_override("font_size", font_size)
			b.pressed.connect(_read.bind(id))
			_list.add_child(b)
		if GameState.readables.is_empty():
			_line(tr("BAG_READ_EMPTY"), 0.6)
		return
	for e: Dictionary in GameState.bag:
		_line("%s  ×%d" % [GameData.item_name(str(e.get("id", ""))), int(e.get("count", 0))])
	if GameState.bag.is_empty():
		_line(tr("BAG_EMPTY"), 0.6)


func _line(text: String, alpha: float = 1.0) -> void:
	var l := Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_size_override("font_size", font_size)
	l.modulate.a = alpha
	_list.add_child(l)


func _read(id: String) -> void:
	var popup := ReadablePopup.find(get_tree())
	if popup:
		popup.open(id)


func _process(_delta: float) -> void:
	var now := Engine.get_process_frames()
	if not visible:
		# 게임이 멈춰 있으면(대화창·모닥불 메뉴 등) 열지 않는다
		if Input.is_action_just_pressed("open_bag") and not get_tree().paused:
			open()
		return
	var popup := ReadablePopup.find(get_tree())
	if now == _opened_frame or (popup and (popup.is_open() or popup.closed_frame == now)):
		return  # 읽는 중이면 키는 팝업 것
	if Input.is_action_just_pressed("open_bag") or Input.is_action_just_pressed("cancel"):
		visible = false
		DialogBox.resume_when_released(get_tree())
	elif Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("move_left"):
		show_tab("read" if tab == "items" else "items")
