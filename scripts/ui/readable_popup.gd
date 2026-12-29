class_name ReadablePopup
extends Control
## 읽을거리 팝업 (편지·명령서·일지). data/readables.json.
## 줍는 순간, 또는 가방의 읽을거리 탭에서 누르면 뜬다. 떠 있는 동안 게임은 멈춘다(get_tree().paused).
## [G·Space·클릭·Esc] = 덮기. 긴 글은 마우스 휠로 넘긴다.
## 부르는 법: ReadablePopup.find(get_tree()).open("letter_moon_tower")

const GROUP := "readable_popup"

## 종이 크기 (화면 픽셀)
@export var paper_size: Vector2 = Vector2(860, 780)
@export var font_size: int = 30
@export var title_size: int = 34

var closed_frame: int = -1       # 덮은 프레임: 뒤에 있는 가방이 같은 Esc로 함께 닫히지 않게
var _paper: Panel
var _title: Label
var _look: Label
var _body: RichTextLabel
var _hint: Label
var _picture: Control     # 그림 (readables.json picture = res:// 그림 파일, 또는 puzzles.json의 id면 그 벽화)
var _picture_id: String = ""
var _picture_tex: Texture2D
var _picture_box: Array = []   # [x, y, 가로, 세로] 종이 안에서
var _body_box: Array = []
var _paper_now: Vector2
var _opened_frame: int = -1
var _on_close: Callable


static func find(tree: SceneTree) -> ReadablePopup:
	return tree.get_first_node_in_group(GROUP) as ReadablePopup


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group("pause_window")
	UiSfx.watch(self, "menu_page", "menu_page")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  # 뒤에 있는 버튼이 눌리지 않게
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_paper = Panel.new()
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.86, 0.79, 0.63)     # 낡은 종이
	box.border_color = Color(0.52, 0.4, 0.24)
	box.set_border_width_all(6)
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 12
	_paper.add_theme_stylebox_override("panel", box)
	add_child(_paper)
	var ink := Color(0.2, 0.13, 0.08)
	_title = _label(title_size, ink)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_look = _label(22, ink.lightened(0.25))
	_look.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body = RichTextLabel.new()
	_body.add_theme_font_size_override("normal_font_size", font_size)
	_body.add_theme_color_override("default_color", ink)
	_body.add_theme_constant_override("line_separation", 6)
	_body.mouse_filter = Control.MOUSE_FILTER_PASS  # 휠로 넘기되 클릭은 팝업이 받는다
	_paper.add_child(_body)
	_picture = Control.new()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.draw.connect(func():
		if _picture_id.begins_with("res://"):
			_picture.draw_texture_rect(_picture_tex, Rect2(Vector2.ZERO, _picture.size), false)
		elif _picture_id != "":
			SunLock.draw_mural(_picture, _picture_id, _picture.size, ink))
	_paper.add_child(_picture)
	_hint = _label(22, ink.lightened(0.2))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _label(size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # 글은 여기서 이미 지금 언어로 골랐다
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.add_child(l)
	return l


func is_open() -> bool:
	return visible


## id = data/readables.json의 id. on_close = 덮은 뒤 부를 함수 (주운 뒤 혼잣말 등)
func open(id: String, on_close: Callable = Callable()) -> void:
	var data := GameData.get_readable(id)
	if data.is_empty():
		return
	_on_close = on_close
	_opened_frame = Engine.get_process_frames()
	_title.text = TextUtil.fill(GameData.localized(data, "title"))
	_look.text = GameData.localized(data, "look") if TranslationServer.get_locale().begins_with("ko") else ""
	_body.text = TextUtil.fill(GameData.localized(data, "body"))
	_body.scroll_to_line(0)
	_picture_id = str(data.get("picture", ""))
	_picture_tex = load(_picture_id) if _picture_id.begins_with("res://") else null  # 붙들고 있어야 그려진다
	_picture.queue_redraw()
	_paper_now = _vec(data.get("paper", []), paper_size)   # 종이 크기·글자 크기·그림 자리를 따로 정한 읽을거리
	_picture_box = data.get("picture_box", [])
	_body_box = data.get("body_box", [])
	_body.add_theme_font_size_override("normal_font_size", int(data.get("font_size", font_size)))
	_hint.text = "[%s] %s   ·   %s" % [PlayerInteract.key_text("interact"), tr("READ_CLOSE_HINT"), tr("READ_KEEP_HINT")]
	_layout()
	visible = true
	get_tree().paused = true


static func _vec(a: Array, otherwise: Vector2) -> Vector2:
	return Vector2(a[0], a[1]) if a.size() == 2 else otherwise


func _layout() -> void:
	var view := get_viewport_rect().size
	_paper.size = _paper_now
	_paper.position = ((view - _paper_now) / 2.0).round()
	_title.position = Vector2(40, 34)
	_title.size = Vector2(_paper_now.x - 80, 44)
	_look.position = Vector2(40, 84)
	_look.size = Vector2(_paper_now.x - 80, 30)
	_body.position = Vector2(70, 136)
	_body.size = Vector2(_paper_now.x - 140, _paper_now.y - 136 - 80)
	if _body_box.size() == 4:
		_body.position = Vector2(_body_box[0], _body_box[1])
		_body.size = Vector2(_body_box[2], _body_box[3])
	if _picture_box.size() == 4:
		_picture.position = Vector2(_picture_box[0], _picture_box[1])
		_picture.size = Vector2(_picture_box[2], _picture_box[3])
	_hint.position = Vector2(20, _paper_now.y - 56)
	_hint.size = Vector2(_paper_now.x - 40, 30)


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == _opened_frame:
		return
	for a in ["cancel", "interact", "dodge", "attack", "ui_accept"]:
		if Input.is_action_just_pressed(a):
			_close()
			return


func _close() -> void:
	visible = false
	closed_frame = Engine.get_process_frames()
	WindowFrame.closed_frame = closed_frame
	var cb := _on_close
	_on_close = Callable()
	if cb.is_valid():
		cb.call()
	DialogBox.resume_when_released(get_tree())
