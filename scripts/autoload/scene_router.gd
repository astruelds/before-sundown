extends Node
## SceneRouter — 장면(맵) 바꾸기. 어느 입구로 들어왔는지 기억한다.
## 예: SceneRouter.go_to("res://scenes/levels/village.tscn", "north_gate")
## 새 맵은 시작할 때 SceneRouter.last_entrance를 보고 테오를 그 입구에 세운다.

var last_entrance: String = ""
var current_scene_path: String = ""


func go_to(scene_path: String, entrance: String = "") -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("SceneRouter: 장면 파일이 없다 — " + scene_path)
		return
	last_entrance = entrance
	current_scene_path = scene_path
	# 지금 장면을 닫고 새 장면을 연다 (이번 프레임이 끝난 뒤에 바뀐다).
	get_tree().change_scene_to_file(scene_path)
