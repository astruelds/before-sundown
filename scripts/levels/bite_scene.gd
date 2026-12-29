class_name BiteScene
extends StoryScene
## 1장 "브람 구하기" 끝 — 물리는 장면 (docs/script_review.md 1장 그대로).
##   ① 마차를 미는 테오의 왼팔 안쪽(십자가 반점 자리)을 뒤에서 온 망자가 문다 → "윽…!"
##   ② 문 망자가 그 자리에서 굳고, 입가부터 잿빛으로 갈라져 가루가 된다. 밤이어도. 은화도 남지 않는다
##   ③ 테오 "…뭐야, 이거?" (대화창)
##   ④ 골목 끝에서 다른 망자들이 다가오고 발리가 이를 드러낸다 → finished
## 1장 맵은 아직 없어서 시험 맵의 팻말(BiteTestBoard)로 본다. 1장을 만들면 "브람 구하기" 끝에서 이 장면을 부르고
## finished 뒤에 다음 대사("절대 물지 마…")를 잇는다. 쓰는 법: player·world를 넣고, 위치 = 마차 자리로 add_child.

@export var walk_mps: float = 1.3
## 물고 있는 시간 / 굳어 있는 시간 / 잿빛이 번지는 시간 / 가루가 되는 시간 (초, 시험값)
@export var bite_s: float = 0.7
@export var freeze_s: float = 0.8
@export var gray_s: float = 1.3
@export var crumble_s: float = 1.6
## 골목 끝에서 다가오는 망자 수와 걸리는 시간 (시험값)
@export var others: int = 4
@export var others_s: float = 2.6
## 장면 동안의 어둠 (0~1). 불붙은 초가의 불빛 둘레는 색이 보인다
@export var scene_dark: float = 0.35

var bali: BaliScout
var made: Array[Node] = []        # 이 장면이 세운 것 (장면을 부른 쪽이 이어 쓰거나 치운다)
var at: Vector2                   # 마차 자리 (맵 좌표)
var _frozen: Array[Node] = []
var _wound: Node2D


func _ready() -> void:
	_run()


func _exit_tree() -> void:
	NightVision.scene_limit = 1.0


func _run() -> void:
	lock()
	player.pose = "push"  # 왼쪽의 마차를 민다. 왼팔이 화면 앞쪽에 온다
	player.aim_override = Vector2.LEFT
	player.arm_show = "bare"
	for n in world.get_children():
		if n is Undead:
			_frozen.append(n)
			n.process_mode = Node.PROCESS_MODE_DISABLED
			(n as Node2D).visible = false
	NightVision.scene_limit = scene_dark
	var cam := get_viewport().get_camera_2d() as FollowCamera
	cam.follow = false
	cam.global_position = at + Vector2(0, -20)
	_put(BurningThatch.new(), at + Vector2(40, -86))
	_put(CrashedCart.new(), at)
	player.global_position = at + Vector2(54, 8)
	bali = BaliScout.new()
	_put(bali, at + Vector2(0, 52))
	bali.set_physics_process(false)  # 스스로 돌아다니지 않게 (맵에 붙인 뒤에 꺼야 꺼진다). 몸짓은 여기서 정한다
	var biter := AshBiter.new()
	biter.face = -1.0
	_put(biter, at + Vector2(300, 8))
	await wait(0.5)
	# ① 뒤에서 다가와 팔을 문다
	await move(biter, player.global_position + Vector2(24, 1), walk_mps).finished
	var t := create_tween()
	t.tween_property(biter, "lean", 1.0, 0.18)
	await t.finished
	_bitten()
	await wait(bite_s)
	# ② 굳었다가 입가부터 잿빛으로 갈라지고, 가루가 되어 흩어진다
	biter.frozen = true
	await wait(freeze_s)
	t = create_tween()
	t.tween_property(biter, "gray", 1.0, gray_s)
	await t.finished
	await wait(0.25)
	SfxCue.play(world, biter.global_position, "ash_crumble")
	for y: float in [-40.0, -26.0, -10.0]:
		ParticleFx.burst(world, biter.global_position + Vector2(0, y), "bite_ash")
	t = create_tween()
	t.tween_property(biter, "crumble", 1.0, crumble_s)
	await t.finished
	made.erase(biter)
	biter.queue_free()
	await wait(0.5)
	# ③
	await talk("ch1_bite_what")
	# ④ 골목 양쪽 끝에서 비틀비틀
	for i in others:
		var side := 1.0 if i % 2 == 0 else -1.0
		var far := Vector2(side * (430.0 + (i / 2) * 60.0), 14.0 + (i * 23) % 40)
		var u := AshBiter.new()
		u.face = -side
		_put(u, at + far)
		create_tween().tween_property(u, "global_position", at + far - Vector2(side * 190.0, 0), others_s)
	await wait(others_s * 0.45)
	bali.now = BaliScout.Sign.CLOSE
	bali.teeth = true
	bali.look(Vector2.RIGHT)
	SfxCue.play(world, bali.global_position, "bali_growl")
	SpeechBubble.say(bali, "bark_bali_growl")
	await wait(others_s * 0.55 + 0.8)
	finished.emit()


## 물린 순간: 붉은 화면 가장자리 + 흔들림 + "윽…!" + 팔의 잇자국. HP가 얼마나 주는지는 1장을 만들 때 정한다
func _bitten() -> void:
	SfxCue.play(world, player.global_position, "body_hit")
	HitFeel.shake_camera(get_tree(), HitFeel.grade("strong"))
	HurtEdge.flash(get_tree(), 0.2)
	SpeechBubble.say(player, "ch1_bite_hurt")
	_wound = Node2D.new()
	_wound.position = player.arm_pos()
	_wound.z_index = 1
	_wound.draw.connect(func() -> void:
		for p: Vector2 in [Vector2(-2, -2), Vector2(2, -1), Vector2(-1, 2), Vector2(1, 6), Vector2(1, 10)]:
			_wound.draw_rect(Rect2(p, Vector2(2, 3)), Color(0.72, 0.08, 0.08)))
	player.add_child(_wound)


func _put(n: Node2D, where: Vector2) -> void:
	world.add_child(n)
	n.global_position = where
	made.append(n)


## 장면을 치우고 게임으로 돌아간다 (시험용 팻말이 부른다)
func clean_up() -> void:
	for n in made:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(_wound):
		_wound.queue_free()
	for n in _frozen:
		if is_instance_valid(n):
			n.process_mode = Node.PROCESS_MODE_INHERIT
			(n as Node2D).visible = true
	(get_viewport().get_camera_2d() as FollowCamera).follow = true
	player.arm_show = ""
	player.aim_override = Vector2.ZERO
	unlock()
	queue_free()


## 불이 옮겨붙은 초가 더미 (임시 그림). 골목을 주황빛으로 비춰 잿빛으로 변하는 모습이 보이게 한다
class BurningThatch extends Node2D:
	const LIGHT_M := 8.0
	var _glow: PointLight2D

	func _ready() -> void:
		add_to_group("light_lure")  # 밤 시야(NightVision)가 이 둘레를 색으로 보여 준다
		_glow = PointLight2D.new()
		_glow.texture = OilTorch._round_light()
		_glow.texture_scale = LIGHT_M * NoiseBus.METER / 128.0
		_glow.color = Color(1.0, 0.9, 0.74)
		_glow.position = Vector2(0, 60)
		add_child(_glow)

	func is_lit() -> bool:
		return true

	func lure_kind() -> String:
		return "skylight"  # 늘 있던 빛: 망자를 부르지 않는다

	func lure_point() -> Vector2:
		return global_position

	func lure_pace_m() -> float:
		return LIGHT_M

	func beast_keep_px() -> float:
		return 0.0

	func vision_radius_px() -> float:
		return LIGHT_M * NoiseBus.METER

	func _process(_delta: float) -> void:
		var t := Time.get_ticks_msec() / 1000.0
		_glow.energy = 0.95 + 0.08 * sin(t * 9.0) + 0.05 * sin(t * 23.0)
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		draw_colored_polygon(PackedVector2Array([Vector2(-58, 0), Vector2(-34, -26), Vector2(30, -30), Vector2(60, 0)]), Color(0.5, 0.38, 0.18))
		for i in 7:
			var x := -42.0 + i * 14.0
			var tall := 26.0 + 9.0 * sin(t * 7.0 + i * 1.9) + (6.0 if i % 2 == 0 else 0.0)
			var tip := Vector2(x + 4.0 * sin(t * 5.0 + i), -14.0 - tall)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 9, -12), tip, Vector2(x + 9, -12)]), Color(1.0, 0.48, 0.14))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 4, -12), tip.lerp(Vector2(x, -12), 0.45), Vector2(x + 4, -12)]), Color(1.0, 0.88, 0.5))


## 옆으로 넘어진 짐마차와 그 아래 깔린 브람 (임시 그림)
class CrashedCart extends Node2D:
	func _draw() -> void:
		var wood := Color(0.45, 0.32, 0.2)
		var line := Color(0.16, 0.1, 0.06)
		# 브람: 다리가 짐칸 밑에 깔려 왼쪽으로 엎드려 있다. 두 팔에 가죽 토시
		draw_rect(Rect2(-72, -15, 46, 15), Color(0.45, 0.32, 0.24))
		draw_rect(Rect2(-72, -15, 46, 15), line, false, 1.0)
		draw_circle(Vector2(-81, -10), 9, Color(0.9, 0.76, 0.62))
		for y: float in [-3.0, 3.0]:
			draw_line(Vector2(-70, y - 5), Vector2(-88, y + 2), TownPerson.SLEEVE, 6.0)
			draw_circle(Vector2(-91, y + 3), 3.0, Color(0.9, 0.76, 0.62))
		draw_rect(Rect2(-40, -46, 78, 46), wood)
		for x: float in [-20.0, 0.0, 20.0]:
			draw_line(Vector2(x, -46), Vector2(x, 0), wood.darkened(0.3), 2.0)
		draw_rect(Rect2(-40, -46, 78, 46), line, false, 2.0)
		for x: float in [-24.0, 22.0]:
			draw_arc(Vector2(x, -54), 14, 0, TAU, 20, line, 4.0)
			for k in 3:
				var d := Vector2.from_angle(PI * k / 3.0) * 13.0
				draw_line(Vector2(x, -54) - d, Vector2(x, -54) + d, wood.lightened(0.1), 2.0)
