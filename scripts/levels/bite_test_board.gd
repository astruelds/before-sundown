class_name BiteTestBoard
extends Interactable
## 시험용 팻말: G = 이야기 장면 하나를 보여 준 뒤 제자리로 돌아온다.
##   bite = 1장 물리는 장면 (밤, 끝나면 피 묻은 붕대) / well = 4장 아침 우물가 (끝나면 깨끗한 붕대)

## 마차가 놓이는 자리 (맵 좌표)
@export var scene_at: Vector2 = Vector2(1250, 1130)
@export var text: String = "1장"
@export_enum("bite", "well") var which: String = "bite"


func _init() -> void:
	kind = "npc"
	label_key = "PROMPT_TEST_BITE"
	prompt_offset = Vector2(0, -60)


func _ready() -> void:
	super()
	if which == "well":
		label_key = "PROMPT_TEST_WELL"


func _on_interact(player: Player) -> void:
	enabled = false
	if which == "well":
		await _show_well(player)
		enabled = true
		return
	var was_night := GameState.is_night
	var home := player.global_position
	player.pose = "climb"  # 어두워지는 동안 못 움직이게
	player.velocity = Vector2.ZERO
	var fade := ScreenFade.new()
	add_child(fade)
	await fade.to(1.0)
	if not was_night:
		TimeManager.start_phase(true)
	var scene := BiteScene.new()
	scene.player = player
	scene.world = get_parent()
	scene.at = scene_at
	get_parent().add_child(scene)
	fade.to(0.0)
	await scene.finished
	await fade.to(1.0)
	scene.clean_up()
	GameState.flags["ch1_arm_bitten"] = true
	GameState.flags.erase("ch4_arm_clean")
	player.global_position = home
	if not was_night:
		TimeManager.start_phase(false)
	await fade.to(0.0)
	fade.queue_free()
	enabled = true


func _show_well(player: Player) -> void:
	var home := player.global_position
	var fade := ScreenFade.new()
	add_child(fade)
	player.pose = "climb"
	await fade.to(1.0)
	var well := OldWell.new()
	well.position = scene_at
	get_parent().add_child(well)
	var scene := WellMorning.new()
	scene.player = player
	scene.world = get_parent()
	scene.well = well
	scene.pip = scene.person("Pip", scene_at, Color(0.35, 0.55, 0.35), false, 54.0)
	scene.bram = scene.person("Bram", scene_at, Color(0.45, 0.36, 0.3), false, 68.0)
	var made: Array[Node] = [well, scene.pip, scene.bram]
	get_parent().add_child(scene)
	await get_tree().create_timer(1.0, false).timeout  # 장면이 제 화면을 어둡게 할 때까지
	fade.to(0.0)
	await scene.finished
	await fade.to(1.0)
	for n in made:
		n.queue_free()
	player.global_position = home
	await fade.to(0.0)
	fade.queue_free()


func _draw() -> void:
	draw_rect(Rect2(-3, -30, 6, 30), Color(0.4, 0.28, 0.16))
	draw_rect(Rect2(-28, -48, 56, 22), Color(0.62, 0.46, 0.28))
	draw_rect(Rect2(-28, -48, 56, 22), Color(0.2, 0.13, 0.08), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(-21, -31), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.15, 0.1, 0.06))
