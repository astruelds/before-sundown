class_name TravelBoard
extends Interactable
## 시험용 팻말: G = 다른 맵으로 (SceneRouter). 본편의 길은 장마다 따로 만든다.

@export_file("*.tscn") var to_scene: String = ""
## 다음 맵의 입구 이름 (비우면 처음 자리)
@export var entrance: String = ""
@export var text: String = "오크링"
## 이 장의 권장 레벨로 맞추고 아래 장비를 갖춘 뒤 떠난다 (0 = 지금 그대로)
@export var ready_chapter: int = 0
@export var ready_weapon: String = ""
@export var ready_armor: String = ""


func _init() -> void:
	kind = "npc"
	label_key = "PROMPT_TEST_TRAVEL"
	prompt_offset = Vector2(0, -60)


func get_label() -> String:
	return tr(label_key).replace("{name}", text)


func _on_interact(_player: Player) -> void:
	if ready_chapter > 0:
		_get_ready()
	SceneRouter.go_to(to_scene, entrance)


## 시험 준비: 앞 장을 건너뛰어도 그 장까지 온 만큼 강하게
func _get_ready() -> void:
	GameState.chapter = maxi(GameState.chapter, ready_chapter)
	var rec := 1
	for c: Dictionary in GameData.progression.get("chapters", []):
		if int(c["chapter"]) == ready_chapter:
			rec = int(c["rec_level"])
	while GameState.level < rec:
		GameState.add_xp(GameState.xp_to_next() - GameState.xp)
	if ready_chapter > 5 and GameState.equipment["accessory"].is_empty():
		GameState.equipment["accessory"] = {"id": RescueScene.NECKLACE}  # 5장 끝에 선물로 받은 셈
	for id: String in [ready_weapon, ready_armor]:
		if id != "":
			GameState.bag_add(id)
			GameState.equip_from_bag(GameState.bag.back())


func _draw() -> void:
	draw_rect(Rect2(-3, -30, 6, 30), Color(0.4, 0.28, 0.16))
	draw_rect(Rect2(-28, -48, 56, 22), Color(0.62, 0.46, 0.28))
	draw_rect(Rect2(-28, -48, 56, 22), Color(0.2, 0.13, 0.08), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(-21, -31), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.15, 0.1, 0.06))
