@tool
class_name ShopKeeper
extends TownPerson
## 가게 주인 (9장 리벤부터, 임시 색 네모). 처음에는 인사를 나누고, 그다음부터는 바로 상점 창이 열린다.
## shop = shops.json types의 이름. stall을 켜면 오른쪽에 좌판을 함께 그린다.

@export var shop: String = "general"
@export var first_talk: String = ""
@export var stall: bool = true


func _init() -> void:
	super._init()
	label_key = "PROMPT_SHOP"
	serves = true


func _on_interact(_player: Player) -> void:
	var met := "met_shop_" + shop
	if first_talk == "" or GameState.flags.get(met, false):
		_open_shop()
		return
	GameState.flags[met] = true
	DialogBox.play(get_tree(), first_talk, _open_shop)


func _open_shop() -> void:
	ShopWindow.find(get_tree()).open(shop)


func _draw() -> void:
	super._draw()
	if not stall:
		return
	var line := Color(0.15, 0.1, 0.08)
	draw_rect(Rect2(20, -30, 90, 26), Color(0.55, 0.4, 0.25))
	draw_rect(Rect2(20, -30, 90, 26), line, false, 1.0)
	for i in 6:
		draw_rect(Rect2(18 + i * 16, -88, 16, 20), Color(0.85, 0.78, 0.62) if i % 2 == 0 else body_color)
	draw_rect(Rect2(18, -88, 96, 20), line, false, 1.0)
	for x: float in [22.0, 106.0]:
		draw_rect(Rect2(x, -68, 4, 38), Color(0.42, 0.3, 0.18))
	for i in 4:
		draw_circle(Vector2(34 + i * 20, -33), 6, Color(0.75, 0.6, 0.35) if i % 2 == 0 else Color(0.5, 0.62, 0.5))
