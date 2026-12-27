class_name TravelBoard
extends Interactable
## 시험용 팻말: G = 다른 맵으로 (SceneRouter). 본편의 길은 장마다 따로 만든다.

@export_file("*.tscn") var to_scene: String = ""
## 다음 맵의 입구 이름 (비우면 처음 자리)
@export var entrance: String = ""
@export var text: String = "오크링"


func _init() -> void:
	kind = "npc"
	label_key = "PROMPT_TEST_TRAVEL"
	prompt_offset = Vector2(0, -60)


func _on_interact(_player: Player) -> void:
	SceneRouter.go_to(to_scene, entrance)


func _draw() -> void:
	draw_rect(Rect2(-3, -30, 6, 30), Color(0.4, 0.28, 0.16))
	draw_rect(Rect2(-28, -48, 56, 22), Color(0.62, 0.46, 0.28))
	draw_rect(Rect2(-28, -48, 56, 22), Color(0.2, 0.13, 0.08), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(-21, -31), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.15, 0.1, 0.06))
