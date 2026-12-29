class_name DialogBox
extends Control
## 화면 아래 대화창 (임시 최소판). 그림 조각: assets/ui/dialog (README.md: UI 3배, 대화 칸 약 1600x264, 아래 여백 104px).
## 글자가 한 자씩 찍힌다(Typewriter). [G·Space]·클릭 = 찍히는 중이면 그 줄을 한 번에, 다 떴으면 다음 줄. [Esc] = 넘기기. 보이는 동안 게임은 멈춘다(get_tree().paused).
## 얼굴 그림은 assets/portraits/<who>_dialog_70x83.png가 있으면 저절로 나온다 (지금은 테오만). 한글 픽셀 글꼴은 나중에(README "남은 것").
## 다른 곳에서 부를 때: DialogBox.find(get_tree()).show_lines([{"name": "테오", "text": "…"}], 끝나면_부를_함수)

const GROUP := "dialog_box"
const DIR := "res://assets/ui/dialog/"
const FACES := "res://assets/portraits/%s_dialog_70x83.png"
## 얼굴 액자 화면 크기 (README: 261x294)와 그 안의 얼굴
const FRAME := Vector2(261, 294)

## UI 배율 (README: 3배)
@export var ui_scale: float = 3.0
## 대화 칸 화면 크기 (픽셀)
@export var box_size: Vector2 = Vector2(1600, 264)
## 화면 아래에서 떨어진 거리 (키 안내 줄 48 + 여백 16 + 40)
@export var bottom_margin: float = 104.0
@export var font_size: int = 40

var _box: NinePatchRect
var _name_tab: NinePatchRect
var _name: Label
var _text: Label
var _arrow: TextureRect
var _frame: NinePatchRect
var _face: TextureRect
var _type: Typewriter
var _lines: Array = []
var _index: int = 0
var _on_done: Callable
var _opened_frame: int = -1
var _time: float = 0.0


static func find(tree: SceneTree) -> DialogBox:
	return tree.get_first_node_in_group(GROUP) as DialogBox


## dialogue.json의 대사를 이어서 보여 준다. 줄마다 "who"가 있으면 그 사람, 없으면 대사 전체의 "who" (이름 = ui.csv NAME_…)
static func play(tree: SceneTree, id: String, on_done: Callable = Callable()) -> void:
	var data: Dictionary = GameData.dialogue.get(id, {})
	var en := TranslationServer.get_locale().begins_with("en")
	var lines: Array = []
	for l: Dictionary in data.get("lines", []):
		var who := str(l.get("who", data.get("who", "")))
		var shown := GameState.player_name if who == "teo" else (tree.root.tr("NAME_" + who.to_upper()) if who != "" else "")
		lines.append({"name": shown, "who": who, "style": str(l.get("style", "")), "text": TextUtil.fill(str(l.get("en" if en else "ko", "")))})
	find(tree).show_lines(lines, on_done)


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS  # 게임이 멈춰도 대화창은 움직인다
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_frame = _nine(load(DIR + "portrait_frame.png"), 9)
	_frame.size = FRAME / (ui_scale * 1.5)
	_frame.scale = Vector2.ONE * ui_scale * 1.5
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.size = Vector2(70, 83) * ui_scale
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_box = _nine(load(DIR + "text_box.png"), 9)
	_box.size = box_size / ui_scale
	_box.scale = Vector2(ui_scale, ui_scale)
	_name_tab = _nine(load(DIR + "name_tab.png"), 5)
	_name_tab.size = Vector2(67, 28)
	_name_tab.scale = Vector2(ui_scale, ui_scale)
	_name = _label(40)
	_text = _label(font_size)
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING  # 찍히는 동안 줄바꿈 자리가 바뀌지 않게
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arrow = TextureRect.new()
	_arrow.texture = load(DIR + "next_arrow.png")
	_arrow.scale = Vector2(ui_scale / 2.0, ui_scale / 2.0)  # 그림이 이미 2배(18x12)
	add_child(_arrow)


func _nine(tex: Texture2D, margin: int) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = tex
	n.patch_margin_left = margin
	n.patch_margin_top = margin
	n.patch_margin_right = margin
	n.patch_margin_bottom = margin
	n.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	n.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(n)
	return n


func _label(size_px: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", Color(1, 0.96, 0.9))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func is_open() -> bool:
	return visible


## lines: [{"name": 말하는 사람(빈 글자면 이름표 없음), "text": 대사, "who": 목소리·얼굴 id, "style": ""·"shout"·"whisper"}], on_done: 다 읽으면 부를 함수
func show_lines(lines: Array, on_done: Callable = Callable()) -> void:
	_lines = lines
	_index = 0
	_on_done = on_done
	_opened_frame = Engine.get_process_frames()
	visible = true
	get_tree().paused = true
	_layout()
	_show_line()


func _layout() -> void:
	var view := get_viewport_rect().size
	var box_pos := Vector2((view.x - box_size.x) / 2.0, view.y - bottom_margin - box_size.y)
	_box.position = box_pos
	_frame.position = box_pos + Vector2(48, 12.0 - FRAME.y)
	_face.position = _frame.position + Vector2((FRAME.x - _face.size.x) / 2.0, FRAME.y - _face.size.y - 18.0)
	_name_tab.position = box_pos + Vector2(48, -28 * ui_scale + 12)
	_name.position = _name_tab.position + Vector2(24, 14)
	_name.size = Vector2(67 * ui_scale - 48, 56)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.position = box_pos + Vector2(64, 52)
	_text.size = Vector2(box_size.x - 128, box_size.y - 80)
	_arrow.position = box_pos + box_size - Vector2(64, 48)


func _show_line() -> void:
	var line: Dictionary = _lines[_index]
	var who := str(line.get("name", ""))
	_name_tab.visible = who != ""
	_name.visible = who != ""
	_name.text = who
	# 이름이 길면 이름표도 넓게 ("약탈자 두목")
	var wide := _name.get_theme_font("font").get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, _name.get_theme_font_size("font_size")).x
	_name_tab.size.x = maxf(67.0, ceilf((wide + 60.0) / ui_scale))
	_name.size.x = _name_tab.size.x * ui_scale - 48.0
	var id := str(line.get("who", "teo" if who == GameState.player_name else ""))
	var face := FACES % id
	var has_face := id != "" and ResourceLoader.exists(face)
	_frame.visible = has_face
	_face.visible = has_face
	if has_face:
		_face.texture = load(face)
	_name_tab.position.x = _box.position.x + 48.0 + (FRAME.x + 6.0 if has_face else 0.0)
	_name.position.x = _name_tab.position.x + 24.0
	_type = Typewriter.new(str(line.get("text", "")), id, str(line.get("style", "")))
	_text.add_theme_font_size_override("font_size", int(font_size * (1.35 if _type.style == "shout" else 1.0)))
	_text.modulate.a = 0.6 if _type.style == "whisper" else 1.0
	_text.text = _type.text
	_text.visible_characters = _type.shown


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_type.advance(delta)
	_text.visible_characters = -1 if _type.is_done() else _type.shown
	_arrow.visible = _type.is_done()
	_arrow.position.y = _box.position.y + box_size.y - 48 + roundf(sin(_time * TAU * 1.5)) * 2.0  # ▼ 까딱
	if Engine.get_process_frames() == _opened_frame:
		return  # 창을 연 그 G가 바로 "다음"이 되지 않게
	if Input.is_action_just_pressed("cancel"):
		_close()
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("dodge") \
			or Input.is_action_just_pressed("attack"):
		if not _type.is_done():
			_type.finish()
			return
		_index += 1
		UiSfx.play("dialog_next")
		if _index >= _lines.size():
			_close()
		else:
			_show_line()


func _close() -> void:
	visible = false
	var tree := get_tree()  # 뒷일이 다른 맵으로 옮기면 이 창은 나무에서 빠지므로 먼저 잡아 둔다
	var cb := _on_done
	_on_done = Callable()
	if cb.is_valid():
		cb.call()  # 다음 창(알림 등)을 바로 열 수도 있다
	resume_when_released(tree)


## 창을 닫은 키(G·Space·클릭·Esc)를 손에서 뗀 뒤에 게임을 다시 움직인다.
## 바로 풀면 같은 G가 게임 쪽에서 "방금 누름"으로 한 번 더 읽혀 기도·공격이 다시 일어난다.
## 그사이 다른 창이 열렸으면 풀지 않는다.
static func resume_when_released(tree: SceneTree) -> void:
	while Input.is_action_pressed("interact") or Input.is_action_pressed("dodge") \
			or Input.is_action_pressed("attack") or Input.is_action_pressed("cancel") \
			or Input.is_action_pressed("ui_accept") or Input.is_action_pressed("open_bag") \
			or Input.is_action_pressed("open_quests"):
		await tree.process_frame
	await tree.process_frame
	for g in [GROUP, "camp_menu", "pause_window"]:
		for n in tree.get_nodes_in_group(g):
			if n is Control and (n as Control).visible:
				return
	if tree.get_meta("pause_hold", false):
		return  # 잠자기처럼 다른 일이 멈춤을 쥐고 있다
	tree.paused = false
