class_name MuralScene
extends Node2D
## 5장 벽화 앞 장면 (docs/script_review.md 5장, docs/story.md "영상 3"). 벽화의 방에 처음 들어서면 한 번 나온다.
##   ① 뒤따라온 브람이 곁에 선다 ② 벽화 다섯 칸이 하나씩 빛난다 ③ 넷째 칸의 십자가 무늬와 테오의 왼팔이 함께 빛난다. 테오가 붕대 감은 왼팔을 움켜쥐고, 자기 반점과 같다는 것을 말한다
##   ④ 브람은 토시 낀 팔을 무심코 움켜쥐고 오래 보다가 등을 돌린다 → 단서 2
## 장면 동안 적의 생각(AI)은 멈춰 둔다.

signal finished
signal _talked

const FLAG := "ch5_mural"
const CLUE := "mural_cross_cave"

## 테오가 서서 보는 자리 / 브람이 서는 자리 (벽화 아래 가운데에서 픽셀)
@export var teo_at: Vector2 = Vector2(60, 86)
@export var bram_at: Vector2 = Vector2(128, 92)
## 핍이 서는 자리 (브람 뒤)
@export var pip_at: Vector2 = Vector2(176, 112)
@export var walk_mps: float = 2.6
## 브람이 말없이 보는 시간 (초, 시험값)
@export var silence_s: float = 2.2
## 장면 동안의 어둠 (0~1)
@export var scene_dark: float = 0.35

var player: Player
var mural: MuralWall
var bram: TownPerson
var pip: TownPerson
## 브람이 걸어 들어오는 곳 / 장면 뒤에 가서 서는 곳 (맵 좌표)
var bram_from: Vector2
var bram_to: Vector2

var _mark: Node2D
var _mark_k: float = 0.0
var _frozen: Array[Node] = []


func _ready() -> void:
	_run()


func _exit_tree() -> void:
	NightVision.scene_limit = 1.0


func _talk(id: String) -> void:
	DialogBox.play(get_tree(), id, func(): _talked.emit())
	await _talked


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _walk(who: Node2D, to: Vector2) -> Tween:
	var t := create_tween()
	t.tween_property(who, "global_position", to, maxf(0.05, who.global_position.distance_to(to) / (walk_mps * NoiseBus.METER)))
	return t


func _dark(to: float) -> void:
	create_tween().tween_method(func(v: float): NightVision.scene_limit = v, NightVision.scene_limit, to, 0.8)


func _run() -> void:
	player.pose = "timing"  # 장면 동안 못 움직이고 공격도 못 한다
	player.aim_override = Vector2.UP
	player.velocity = Vector2.ZERO
	for n in mural.get_parent().get_children():
		if n is Undead:
			_frozen.append(n)
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := get_viewport().get_camera_2d() as FollowCamera
	cam.follow = false
	cam.global_position = mural.global_position + Vector2(0, 150)
	_dark(scene_dark)
	bram.global_position = bram_from
	bram.visible = true
	var pip_to := pip.global_position
	pip.global_position = bram_from + Vector2(-44, 14)
	pip.visible = true
	_walk(pip, mural.global_position + pip_at)
	_walk(player, mural.global_position + teo_at)
	await _walk(bram, mural.global_position + bram_at).finished
	for i in MuralWall.PANELS:
		mural.glow(i)
		await _wait(0.9)
		await _talk("ch5_mural_%d" % (i + 1))
		mural.glow(i, 0.35)
	# 무늬가 테오의 팔과 겹친다
	mural.glow(MuralWall.CROSS_PANEL)
	_mark = Node2D.new()
	_mark.position = player.arm_pos()  # 붕대 감은 왼팔 위로 비친다
	_mark.z_index = 2
	_mark.draw.connect(func():
		_mark.draw_circle(Vector2.ZERO, 13.0, Color(0.9, 0.95, 1.0, 0.7 * _mark_k))
		MuralWall.draw_pattern(_mark, Vector2(0, -3), 10.0, Color(MuralWall.PATTERN, _mark_k)))
	player.add_child(_mark)
	var t := create_tween()
	t.tween_method(_shine, 0.0, 1.0, 0.8)
	t.tween_interval(0.8)
	t.tween_method(_shine, 1.0, 0.0, 0.8)
	await t.finished
	_mark.queue_free()
	player.arm_grip = true  # 붕대 감은 자기 왼팔을 움켜쥔다
	await _talk("ch5_mural_teo")
	bram.grip_arm = true
	await _wait(silence_s)
	await _talk("ch5_mural_bram")
	player.arm_grip = false
	bram.grip_arm = false
	mural.glow(MuralWall.CROSS_PANEL, 0.35)
	_walk(pip, pip_to)
	_walk(bram, bram_to)  # 말없이 등을 돌려 앞서 간다
	GameState.flags[FLAG] = true
	if GameState.add_readable(CLUE):
		Toast.say(get_tree(), tr("TOAST_CLUE").replace("{name}", tr("CLUE_MURAL")))
	_dark(1.0)
	cam.follow = true
	for n in _frozen:
		if is_instance_valid(n):
			n.process_mode = Node.PROCESS_MODE_INHERIT
	player.pose = ""
	player.aim_override = Vector2.ZERO
	player.queue_redraw()
	finished.emit()
	await _wait(6.0)  # 브람이 다 걸어갈 때까지 (걸음이 이 노드에 달려 있다)
	queue_free()


func _shine(v: float) -> void:
	_mark_k = v
	mural.pattern = v
	_mark.queue_redraw()
