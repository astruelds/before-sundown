@tool
class_name FoodMerchant
extends TownPerson
## 떠돌이 음식 상인과 좌판 (4장부터, 임시 색 네모). G = 처음이면 인사를 나눈 뒤, 다음부터는 바로 상점 창이 열린다.
## 그림이 생기면 _draw만 바꾼다.

## 상점 종류 (shops.json types)
@export var shop: String = "peddler"
## 처음 만났을 때의 대사 (dialogue.json)
@export var first_talk: String = "ch4_merchant_first"

const MET := "met_food_merchant"


func _init() -> void:
	super._init()
	label_key = "PROMPT_SHOP"
	serves = true
	prompt_offset = Vector2(0, -112)  # 천막 위로


## 숨어 있던 좌판을 연다 (4장: 마을을 되찾은 뒤)
func open_stall() -> void:
	visible = true
	can_talk = true
	enabled = true


func _on_interact(_player: Player) -> void:
	if GameState.flags.get(MET, false):
		_open_shop()
		return
	GameState.flags[MET] = true
	DialogBox.play(get_tree(), first_talk, _open_shop)


func _open_shop() -> void:
	ShopWindow.find(get_tree()).open(shop)


func _draw() -> void:
	var line := Color(0.15, 0.1, 0.08)
	# 좌판: 상인의 오른쪽. 기둥 둘, 줄무늬 천막, 빵과 사과를 올린 판
	for x: float in [26.0, 112.0]:
		draw_rect(Rect2(x, -78, 5, 78), Color(0.42, 0.3, 0.18))
	for i in 6:
		draw_rect(Rect2(20 + i * 17, -92, 17, 22), Color(0.85, 0.78, 0.62) if i % 2 == 0 else Color(0.72, 0.4, 0.28))
	draw_rect(Rect2(20, -92, 102, 22), line, false, 1.0)
	draw_rect(Rect2(24, -30, 94, 26), Color(0.55, 0.4, 0.25))
	draw_rect(Rect2(24, -30, 94, 26), line, false, 1.0)
	for i in 3:
		draw_rect(Rect2(31 + i * 15, -38, 12, 8), Color(0.82, 0.6, 0.32))
		draw_circle(Vector2(84 + i * 11, -34), 5, Color(0.78, 0.25, 0.2))
	super._draw()
