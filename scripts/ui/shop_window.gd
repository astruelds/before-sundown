class_name ShopWindow
extends Control
## 상점 창 (shops.json selling). 탭 두 개: [사기] [팔기]. 규칙과 값은 Shop, 이 창은 보여 주고 누르기만 한다.
## - 사기: [1개] [5개]. 돈이나 가방 자리가 모자라면 눌리지 않는다. 산 것은 가방으로 간다.
## - 팔기: 이 상점이 사 주는 것만 보인다. [1개] [모두], 잡동사니가 있으면 [잡동사니 모두 팔기].
## - 되사기: 팔기 탭 아래. 창을 닫기 전까지 최근 10번, 판 값 그대로.
## 열려 있는 동안 게임은 멈춘다. [A·D] = 탭 바꾸기, [G·Esc·Tab] = 나가기.
## 다른 곳에서 부를 때: ShopWindow.find(get_tree()).open("peddler")

const GROUP := "shop_window"
const TABS := ["buy", "sell"]
const GRAY := Color(0.68, 0.68, 0.7)

@export var window_size: Vector2 = Vector2(1100, 760)

var shop: String = ""
var tab: String = "buy"
var _panel: Panel
var _title: Label
var _money: Label
var _tab_buttons: Dictionary = {}
var _scroll: ScrollContainer
var _list: VBoxContainer
var _sold: Array = []            # 되사기 [{"id", "count", "price"}] (새것이 앞)
var _opened_frame: int = -1


static func find(tree: SceneTree) -> ShopWindow:
	return tree.get_first_node_in_group(GROUP) as ShopWindow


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
	box.bg_color = Color8(20, 24, 44, 245)
	box.border_color = Color(0.88, 0.75, 0.44)
	box.set_border_width_all(3)
	_panel.add_theme_stylebox_override("panel", box)
	_panel.size = window_size
	add_child(_panel)
	_title = _label(Vector2(40, 24), 36, BagWindow.GOLD)
	_money = _label(Vector2(window_size.x - 640, 28), 28, Color(1, 0.95, 0.8))
	_money.size.x = 600
	_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in TABS.size():
		var b := Button.new()
		b.name = "Tab_" + str(TABS[i])
		b.text = "SHOP_TAB_" + str(TABS[i]).to_upper()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 28)
		b.position = Vector2(40 + 190 * i, 88)
		b.size = Vector2(180, 52)
		b.pressed.connect(show_tab.bind(TABS[i]))
		_panel.add_child(b)
		_tab_buttons[TABS[i]] = b
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.position = Vector2(40, 164)
	_scroll.size = Vector2(window_size.x - 80, window_size.y - 164 - 70)
	_panel.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 16)
	_scroll.add_child(pad)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	pad.add_child(_list)
	var hint := _label(Vector2(40, window_size.y - 50), 20, Color(1, 1, 1, 0.7))
	hint.name = "Hint"


func _label(at: Vector2, size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.position = at
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	_panel.add_child(l)
	return l


func is_open() -> bool:
	return visible


## which = shops.json types의 이름
func open(which: String) -> void:
	shop = which
	_sold.clear()
	_opened_frame = Engine.get_process_frames()
	_panel.position = ((get_viewport_rect().size - window_size) / 2.0).round()
	_title.text = tr("SHOP_" + which.to_upper())
	(_panel.get_node("Hint") as Label).text = "[%s·%s] %s" % [PlayerInteract.key_text("interact"), PlayerInteract.key_text("cancel"), tr("SHOP_LEAVE")]
	visible = true
	get_tree().paused = true
	show_tab("buy")


func show_tab(which: String) -> void:
	tab = which
	for t: String in _tab_buttons:
		(_tab_buttons[t] as Button).button_pressed = t == tab
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_money.text = "%s   %s %d/%d" % [Shop.money_text(GameState.money_copper), tr("BAG_TITLE"), GameState.bag.size(), GameState.bag_slots()]
	if tab == "buy":
		for id: String in Shop.goods(shop):
			_buy_row(id)
	else:
		_fill_sell()


func _buy_row(id: String) -> void:
	var price := Shop.buy_price(shop, id)
	var row := BagWindow._row(_list)
	BagWindow._text(row, GameData.item_name(id), 260)
	BagWindow._text(row, _effect(id), 200, BagWindow.SOFT)
	BagWindow._text(row, tr("SHOP_OWNED").replace("{n}", str(_owned(id))), 130, Color(BagWindow.SOFT, 0.7))
	BagWindow._spacer(row)
	BagWindow._text(row, Shop.money_text(price), 0, BagWindow.GOLD)
	for n: int in [1, 5]:
		var b := BagWindow._button(row, tr("SHOP_COUNT").replace("{n}", str(n)), func(): _do(func(): buy(id, n)))
		b.name = "Buy_%s_%d" % [id, n]
		b.custom_minimum_size.x = 84
		var why := "SHOP_NO_MONEY" if GameState.money_copper < price * n else ("TOAST_BAG_FULL" if GameState.bag_room(id) < n else "")
		b.disabled = why != ""
		b.tooltip_text = tr(why) if why != "" else Shop.money_text(price * n)


## 음식 = 배부름, 약 = HP. 나머지는 비워 둔다
func _effect(id: String) -> String:
	if GameData.foods.has(id):
		return tr("SHOP_FULLNESS").replace("{n}", str(int(GameData.foods[id].get("fullness", 0))))
	for table: Dictionary in [GameData.medicines, GameData.materials]:
		if bool(table.get(id, {}).get("effect", {}).get("cure_poison", false)) and int(table[id].get("heal_pct", 0)) == 0:
			return tr("SHOP_CURE")
	if GameData.medicines.has(id):
		return "HP +%d%%" % int(GameData.medicines[id].get("heal_pct", 0))
	return ""


## 지금 가진 수: 가방 + 퀵슬롯
func _owned(id: String) -> int:
	var n := GameState.bag_count(id)
	for slot: String in GameState.quick_items:
		if str(GameState.quick_items[slot].get("id", "")) == id:
			n += int(GameState.quick_items[slot].get("count", 0))
	return n


func buy(id: String, n: int) -> bool:
	var cost := Shop.buy_price(shop, id) * n
	if GameState.money_copper < cost or GameState.bag_room(id) < n:
		return false
	GameState.add_money(-cost)
	GameState.bag_add(id, n)
	return true


func _fill_sell() -> void:
	var junk := 0
	var any := false
	for e: Dictionary in GameState.bag:
		var id := str(e.get("id", ""))
		var price := Shop.sell_price(shop, id)
		if price <= 0:
			continue
		any = true
		var n := int(e.get("count", 0))
		if GameData.junk.has(id):
			junk += price * n
		var row := BagWindow._row(_list)
		BagWindow._text(row, "%s  ×%d" % [GameData.item_name(id), n], 400, GRAY if GameData.junk.has(id) else Color.WHITE)
		BagWindow._spacer(row)
		BagWindow._text(row, Shop.money_text(price), 0, BagWindow.GOLD)
		var one := BagWindow._button(row, tr("SHOP_COUNT").replace("{n}", "1"), func(): _do(func(): sell(e, 1)))
		one.name = "Sell_%s_1" % id
		one.custom_minimum_size.x = 84
		var all := BagWindow._button(row, tr("SHOP_ALL"), func(): _do(func(): sell(e, n)))
		all.name = "Sell_%s_all" % id
		all.custom_minimum_size.x = 84
		all.tooltip_text = Shop.money_text(price * n)
	if not any:
		BagWindow._text(BagWindow._row(_list), tr("SHOP_NOTHING"), 0, Color(1, 1, 1, 0.6))
	if junk > 0:
		var row := BagWindow._row(_list)
		BagWindow._spacer(row)
		var b := BagWindow._button(row, "%s  (%s)" % [tr("SHOP_SELL_JUNK"), Shop.money_text(junk)], func(): _do(sell_junk))
		b.name = "SellJunk"
	if _sold.is_empty():
		return
	_list.add_child(HSeparator.new())
	BagWindow._text(BagWindow._row(_list), tr("SHOP_BUYBACK_TITLE"), 0, BagWindow.GOLD)
	for i in _sold.size():
		var s: Dictionary = _sold[i]
		var row := BagWindow._row(_list)
		BagWindow._text(row, "%s  ×%d" % [GameData.item_name(s["id"]), s["count"]], 400)
		BagWindow._spacer(row)
		BagWindow._text(row, Shop.money_text(s["price"]), 0, BagWindow.GOLD)
		var b := BagWindow._button(row, tr("SHOP_BUYBACK"), func(): _do(func(): buy_back(s)))
		b.name = "Back_%d" % i
		b.disabled = GameState.money_copper < int(s["price"]) or GameState.bag_room(s["id"]) < int(s["count"])


## 가방의 그 칸에서 n개를 판다
func sell(e: Dictionary, n: int) -> void:
	var id := str(e.get("id", ""))
	n = mini(n, int(e.get("count", 0)))
	var got := Shop.sell_price(shop, id) * n
	if got <= 0:
		return
	e["count"] = int(e["count"]) - n
	if int(e["count"]) <= 0:
		GameState.bag_discard(e)
	GameState.add_money(got)
	_sold.push_front({"id": id, "count": n, "price": got})
	_sold.resize(mini(_sold.size(), int(GameData.shops.get("selling", {}).get("buyback", {}).get("count", 10))))


func sell_junk() -> void:
	for e: Dictionary in GameState.bag.duplicate():
		if GameData.junk.has(e.get("id", "")):
			sell(e, int(e["count"]))


func buy_back(s: Dictionary) -> void:
	if GameState.money_copper < int(s["price"]) or GameState.bag_room(s["id"]) < int(s["count"]):
		return
	GameState.add_money(-int(s["price"]))
	GameState.bag_add(s["id"], s["count"])
	_sold.erase(s)


## 바꾸고 나서 창을 다시 그린다 (굴려 둔 자리는 그대로)
func _do(change: Callable) -> void:
	var at := _scroll.scroll_vertical
	change.call()
	show_tab.call_deferred(tab)
	_scroll.set_deferred("scroll_vertical", at)


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == _opened_frame:
		return
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("open_bag"):
		visible = false
		DialogBox.resume_when_released(get_tree())
	elif Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("move_left"):
		show_tab("sell" if tab == "buy" else "buy")
