class_name BagWindow
extends Control
## 가방 창 (Tab). 지금은 탭 두 개: "물건" · "읽을거리"(편지·일지, 누르면 다시 읽는다).
## 물건 탭: 위 = 손에 든 것·등에 멘 것·입은 것·퀵슬롯 1~4(누르면 가방으로 뺌), 아래 = 가방에 든 것.
##   장비 줄의 [들기]·[등에]·[입기] = 갈아 걸치기 (지금 것과 견준 ▲▼), [7]~[9] = 장비 퀵슬롯에 등록(다시 누르면 풀림), 음식·약 줄의 [1]~[4] = 그 퀵슬롯에 넣기.
##   규칙은 GameState.equip_from_bag · quick_put · quick_take_out에 있다. 이 창은 보여 주고 누르기만 한다.
##   [버리기]는 두 번 눌러야 버려진다. 제목 옆 숫자 = 쓴 칸 / 전체 칸.
## 칸 그림·끌어다 놓기는 가방 단계(roadmap 2-4)에서 이 창에 붙인다.
## 열려 있는 동안 게임은 멈춘다. [Tab·Esc] = 닫기, [A·D] = 탭 바꾸기.
## 읽을거리는 칸을 차지하지 않고 버리거나 팔 수 없다 (data/readables.json rules).

const GROUP := "bag_window"
const TABS := ["items", "read"]
const GOLD := Color(0.95, 0.82, 0.5)
const SOFT := Color(0.78, 0.82, 0.92)
const BETTER := Color(0.55, 0.92, 0.55)
const WORSE := Color(0.95, 0.5, 0.45)
const NAME_W := 300.0             # 이름 칸 너비 (줄을 맞춘다)

@export var window_size: Vector2 = Vector2(1300, 880)
@export var font_size: int = 28

var tab: String = "items"
var _panel: Panel
var _tab_buttons: Dictionary = {}
var _head: VBoxContainer          # 물건 탭 위쪽: 걸친 것과 퀵슬롯 (굴러가지 않는다)
var _list: VBoxContainer
var _scroll: ScrollContainer
var _slots_label: Label         # 제목 옆 "12 / 18"
var _to_drop: Dictionary = {}   # [버리기]를 한 번 누른 칸 (한 번 더 누르면 버린다)
var _opened_frame: int = -1


static func find(tree: SceneTree) -> BagWindow:
	return tree.get_first_node_in_group(GROUP) as BagWindow


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group("pause_window")
	UiSfx.watch(self)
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
	_slots_label = Label.new()
	_slots_label.add_theme_font_size_override("font_size", 28)
	_slots_label.position = Vector2(150, 31)
	_panel.add_child(_slots_label)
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
	_head = VBoxContainer.new()
	_head.position = Vector2(40, 156)
	_head.size = Vector2(window_size.x - 80, 0)
	_head.add_theme_constant_override("separation", 6)
	_panel.add_child(_head)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	var pad := MarginContainer.new()  # 오른쪽 스크롤 막대와 단추가 겹치지 않게
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_child(_list)
	_scroll.add_child(pad)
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
	_to_drop = {}
	show_tab(tab)


func show_tab(which: String) -> void:
	tab = which
	for t: String in _tab_buttons:
		(_tab_buttons[t] as Button).button_pressed = t == tab
	for box: VBoxContainer in [_head, _list]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	_head.visible = tab == "items"
	_slots_label.text = "%d / %d" % [GameState.bag.size(), GameState.bag_slots()]
	if GameState.bag_full():
		_slots_label.text += "   " + tr("BAG_FULL_HINT")
	_slots_label.add_theme_color_override("font_color", HudBagButton.fill_color())
	var top := 160.0 if tab == "read" else 400.0
	_scroll.position = Vector2(40, top)
	_scroll.size = Vector2(window_size.x - 80, window_size.y - top - 70)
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
	_fill_head()
	for e: Dictionary in GameState.bag:
		_item_row(e)
	if GameState.bag.is_empty():
		_line(tr("BAG_EMPTY"), 0.6)


# ---------------------------------------------------------------- 물건 탭

func _fill_head() -> void:
	for pair: Array in [["BAG_HAND", GameState.hand_gear()], ["BAG_BACK", GameState.equipment["back_weapon"]],
			["BAG_BODY", GameState.equipment["armor"]]]:
		var e: Dictionary = pair[1]
		var id := str(e.get("id", ""))
		var row := _row(_head)
		_text(row, tr(pair[0]), 90, GOLD)
		_text(row, GameData.item_name(id) if id != "" else tr("BAG_NONE"), NAME_W)
		if id != "":
			_text(row, _stat_text(e), 0, SOFT)
		var neck := str(GameState.equipment["accessory"].get("id", ""))
		if pair[0] == "BAG_BODY" and neck != "":  # 장신구 3칸은 나중에. 지금은 빌린 목걸이만 보여 준다
			_spacer(row)
			_text(row, tr("BAG_NECK"), 0, GOLD)
			_text(row, GameData.item_name(neck) + (tr("BAG_BORROWED") if GameState.equipment["accessory"].get("borrowed", false) else ""), 0)
		if pair[0] == "BAG_BACK":
			_text(row, "" if id == "" else tr("BAG_SWAP_HINT").replace("{key}", PlayerInteract.key_text("swap_weapon")), 0, Color(SOFT, 0.6))
			_spacer(row)
			var off := _button(row, tr("BAG_TO_BAG"), func(): _do(GameState.back_to_bag))
			off.name = "BackOff"
			off.visible = id != ""
	var quick := _row(_head)
	_text(quick, tr("BAG_QUICK"), 90, GOLD)
	for slot: String in PlayerQuickItems.SLOTS:
		var q: Dictionary = GameState.quick_items.get(slot, {})
		var has := int(q.get("count", 0)) > 0
		var b := _button(quick, "%s  %s" % [slot, "%s ×%d" % [GameData.item_name(str(q["id"])), int(q["count"])] if has else "—"],
			func(): _do(func(): GameState.quick_take_out(slot)))
		b.name = "Quick_" + slot
		b.custom_minimum_size.x = 266
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 20)
		b.tooltip_text = tr("BAG_QUICK_OUT") if has else ""
		b.disabled = not has
	_head.add_child(HSeparator.new())


## 가방에 든 것 한 줄: 이름 · (장비) 수치와 ▲▼, [들기] / (음식·약) [1]~[4] / (나머지) 이름만
func _item_row(e: Dictionary) -> void:
	var id := str(e.get("id", ""))
	var row := _row(_list)
	var slot := GameData.gear_slot_of(id)
	var n := int(e.get("count", 0))
	_text(row, GameData.item_name(id) + ("" if slot != "" else "  ×%d" % n), NAME_W)
	if slot != "":
		_text(row, _stat_text(e), 0, SOFT)
		var diff := _compare(id, slot)
		if diff != 0:
			_text(row, ("▲%d" if diff > 0 else "▼%d") % absi(diff), 0, BETTER if diff > 0 else WORSE)
		_spacer(row)
		var heavy := GameState.gear_too_heavy(id)
		var b := _button(row, tr("BAG_TOO_HEAVY") if heavy else tr("BAG_WEAR" if slot == "armor" else "BAG_HOLD"),
			func(): _do(func(): GameState.equip_from_bag(e)))
		b.name = "Equip_" + id
		b.disabled = heavy
		if slot != "armor" and not heavy:
			var back := _button(row, tr("BAG_ON_BACK"), func(): _do(func(): GameState.equip_from_bag(e, true)))
			back.name = "Back_" + id
			for one: Button in [b, back]:
				one.custom_minimum_size.x = 76
			for key: String in PlayerSwap.GEAR_KEYS:
				var set_here := str(e.get("gear_key", "")) == key
				var k := _button(row, key, func(): _do(func(): GameState.toggle_gear_key(e, key)))
				k.name = "Key_%s_%s" % [id, key]
				k.custom_minimum_size.x = 44
				k.tooltip_text = tr("BAG_KEY_OFF" if set_here else "BAG_QUICK_PUT").replace("{n}", key)
				if set_here:  # 등록된 칸은 금빛으로
					k.add_theme_stylebox_override("normal", k.get_theme_stylebox("hover"))
					k.add_theme_color_override("font_color", GOLD)
	elif GameData.is_quick_item(id):
		_spacer(row)
		for q: String in PlayerQuickItems.SLOTS:
			var b := _button(row, q, func(): _do(func(): GameState.quick_put(id, q)))
			b.name = "Put_%s_%s" % [id, q]
			b.custom_minimum_size.x = 52
			b.tooltip_text = tr("BAG_QUICK_PUT").replace("{n}", q)
	else:
		_spacer(row)
	var sure := is_same(_to_drop, e)  # 같은 칸인가 (내용이 아니라 그 칸 자체)
	var drop := _button(row, tr("BAG_DROP_SURE" if sure else "BAG_DROP"), func(): _do_drop(e))
	drop.name = "Drop_" + id
	drop.custom_minimum_size.x = 84
	if sure:
		drop.add_theme_color_override("font_color", WORSE)


## [버리기]: 한 번 누르면 "정말?", 같은 단추를 한 번 더 누르면 그 칸을 통째로 버린다
func _do_drop(e: Dictionary) -> void:
	var sure := is_same(_to_drop, e)
	_do(func():
		if sure:
			GameState.bag_discard(e)
		else:
			_to_drop = e)


## 바꾸고 나서 창을 다시 그린다 (굴려 둔 자리는 그대로)
func _do(change: Callable) -> void:
	var at := _scroll.scroll_vertical
	_to_drop = {}  # 다른 것을 누르면 버리기는 취소
	change.call()
	show_tab.call_deferred("items")  # 누른 단추를 지금 지우지 않고 한 박자 뒤에
	_scroll.set_deferred("scroll_vertical", at)


## 장비의 수치 한 줄: 무기 "공격력 14 · 거리 2.1m", 방패 "막기 60 · 내구도 70/70", 갑옷 "방어 15% · 내구도 …"
func _stat_text(e: Dictionary) -> String:
	var id := str(e.get("id", ""))
	var out := PackedStringArray([tr({"hand_weapon": "BAG_STAT_DAMAGE", "shield": "BAG_STAT_BLOCK", "armor": "BAG_STAT_DEFENSE"}[GameData.gear_slot_of(id)])
		.replace("{n}", str(_score(id)))])
	if GameData.weapons.has(id):
		var t := GameData.weapon_type_of(id)
		out.append(tr("BAG_STAT_REACH").replace("{n}", "%.1f" % float(t.get("hit_zone", {}).get("outer_m", t.get("range_m", 0)))))
	else:
		var full: Variant = (GameData.shields.get(id, GameData.armors.get(id, {})) as Dictionary).get("durability")
		if full != null:
			out.append(tr("BAG_STAT_DURABILITY").replace("{n}", str(ceili(float(e.get("durability", full))))).replace("{m}", str(int(full))))
	return " · ".join(out)


## 견줄 때 쓰는 대표 수치: 무기 = 공격력 × 크기 배율, 방패 = 막기 점수, 갑옷 = 방어 %
func _score(id: String) -> int:
	if GameData.weapons.has(id):
		return roundi(float(GameData.weapons[id].get("damage", 0)) * float(GameData.weapon_type_of(id).get("dmg", 1.0)))
	if GameData.shields.has(id):
		return roundi(float(GameData.shields[id].get("block", 0)) * 100.0)
	return roundi(float(GameData.armors.get(id, {}).get("defense", 0)) * 100.0)


## 지금 같은 칸에 걸친 것보다 얼마나 나은가 (같은 칸이 비어 있으면 0 = 견주지 않음)
func _compare(id: String, slot: String) -> int:
	var now := str(GameState.equipment[slot].get("id", ""))  # 손에 든 것과 견준다 (등에 멘 것은 견주지 않음)
	return _score(id) - _score(now) if now != "" else 0


## 아래 넷은 상점 창(ShopWindow)도 함께 쓴다
static func _row(box: VBoxContainer) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.custom_minimum_size.y = 48
	r.add_theme_constant_override("separation", 12)
	box.add_child(r)
	return r


static func _spacer(row: HBoxContainer) -> void:
	var s := Control.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(s)


static func _text(row: HBoxContainer, text: String, width: float, color: Color = Color.WHITE) -> void:
	var l := Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.custom_minimum_size.x = width
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", color)
	row.add_child(l)


static func _button(row: HBoxContainer, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(110, 44)
	b.add_theme_font_size_override("font_size", 22)
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color8(44, 52, 84) if state == "normal" else Color8(70, 80, 120)
		box.border_color = Color(GOLD, 0.5 if state == "normal" else 1.0)
		box.set_border_width_all(2)
		box.set_content_margin_all(4)
		b.add_theme_stylebox_override(state, box)
	b.pressed.connect(on_press)
	row.add_child(b)
	return b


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
