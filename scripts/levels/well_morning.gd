class_name WellMorning
extends StoryScene
## 4장 아침, 교회 우물가 (docs/script_review.md 4장). 묶인 약탈자들 장면과 종지기의 별 보상 사이에 나온다.
##   ① 테오가 피에 전 붕대를 풀어 씻는다: 물린 자리는 흉터 없이 아물었고 십자가 반점이 보인다
##   ② 핍이 어깨 너머로 본다 "문신 했네?"  ③ 브람이 새 붕대를 건넨다 → 이때부터 깨끗한 붕대 (GameState.arm_state)
## 쓰는 법: player·world·well·pip·bram을 넣고 add_child → finished

@export var walk_mps: float = 2.0
## 붕대를 풀고 감는 데 걸리는 시간 / 풀린 팔을 말없이 보는 시간 (초, 시험값)
@export var unwrap_s: float = 1.6
@export var wrap_s: float = 1.2
@export var look_s: float = 0.9

var well: OldWell
var pip: TownPerson
var bram: TownPerson


func _ready() -> void:
	_run()


func _run() -> void:
	lock()
	await fade(1.0)
	var at := well.global_position
	player.set_elevated(0.0)
	player.pose = "timing"  # 못 움직이지만 평소 모습으로 선다
	player.aim_override = Vector2.LEFT  # 우물을 보고 서면 왼팔이 화면 앞쪽
	player.global_position = at + Vector2(46, 8)
	player.arm_show = "blood"
	player.arm_wrap = 1.0
	pip.global_position = at + Vector2(100, 22)
	bram.global_position = at + Vector2(92, 68)
	var cam := get_viewport().get_camera_2d() as FollowCamera
	cam.follow = false
	cam.global_position = at + Vector2(30, 40)
	await wait(0.3)
	await fade(0.0)
	await wait(0.4)
	# ① 헌 붕대를 풀어 씻는다
	await _roll(0.0, unwrap_s)
	player.arm_show = "bare"
	well.cloth = true
	SfxCue.play(world, at, "well_wash")
	await wait(look_s)
	await talk("ch4_well_healed")
	# ②
	await move(pip, player.global_position + Vector2(32, -8), walk_mps).finished
	await talk("ch4_well_tattoo")
	# ③
	await move(bram, player.global_position + Vector2(6, 36), walk_mps).finished
	await talk("ch4_well_bandage")
	player.arm_show = "clean"
	await _roll(1.0, wrap_s)
	GameState.flags["ch4_arm_clean"] = true
	await wait(0.5)
	player.arm_show = ""
	player.aim_override = Vector2.ZERO
	cam.follow = true
	unlock()
	done()


func _roll(to: float, seconds: float) -> void:
	var t := create_tween()
	t.tween_property(player, "arm_wrap", to, seconds)
	await t.finished
