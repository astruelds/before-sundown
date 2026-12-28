class_name Campfire
extends Interactable
## 쉼터 모닥불 (임시 그림: 장작 + 흔들리는 불꽃). 앞에서 G → 모닥불 메뉴 (CampMenu).
## 메뉴에서 "자기"를 고르면 화면이 어두워졌다 밝아지고 HP 가득, 이 모닥불 앞이 다시 시작 자리가 된다.
## 빛(PointLight2D)과 "불빛이 망자를 부른다"는 1-11, 낮/밤 넘기기는 1-12에서.

## 잔 뒤 다시 시작하는 자리 (모닥불에서 얼마나 떨어진 곳)
@export var wake_offset: Vector2 = Vector2(0, 40)
## 불꽃이 흔들리는 빠르기
@export var flicker_hz: float = 6.0

var _time: float = 0.0
var _crackle: AudioStreamPlayer2D   # 타닥거리는 소리 (sfx_cues.json fire_burn)
var _embers: CPUParticles2D   # 날아오르는 불티 (data/fx.json campfire_embers)


func _init() -> void:
	kind = "campfire"
	label_key = "PROMPT_CAMPFIRE"
	prompt_offset = Vector2(0, -64)


func _ready() -> void:
	super._ready()
	# 발밑만 막는 작은 몸 (테오가 불 위로 걸어 지나가지 않게)
	var body := StaticBody2D.new()
	body.collision_layer = 32  # 6번 층 = 소품
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(36, 14)
	cs.shape = shape
	cs.position = Vector2(0, -6)
	body.add_child(cs)
	add_child(body)


func _process(delta: float) -> void:
	_time += delta
	_update_embers()
	queue_redraw()


## 지금 타고 있나 (들판·야영 모닥불은 켜고 끌 수 있다)
func _burning() -> bool:
	return true


## 타는 동안 불티가 계속 날아오르고, 불을 붙이는 순간에는 확 튀며 소리가 난다
func _update_embers() -> void:
	if _burning() == (_embers != null):
		return
	if _burning():
		_embers = ParticleFx.attach(self, Vector2(0, -14), "campfire_embers")
		_crackle = SfxCue.loop_on(self, "fire_burn")
		if _time > 0.5:  # 맵이 열릴 때부터 타던 불은 조용히
			SfxCue.play(self, global_position, "fire_ignite")
			ParticleFx.burst(self, global_position + Vector2(0, -12), "campfire_ignite")
	else:
		ParticleFx.fade_out(_embers)
		SfxCue.stop_loop(_crackle)
		_embers = null


func _on_interact(player: Player) -> void:
	var menu := CampMenu.find(get_tree())
	if menu == null:
		return
	menu.open(func(item: String):
		if item == "sleep" and player.health:
			player.health.sleep_at(global_position + wake_offset))


func _draw() -> void:
	# 장작 두 개 (엇갈림)
	draw_line(Vector2(-18, -2), Vector2(16, -10), Color(0.35, 0.22, 0.12), 7.0)
	draw_line(Vector2(-16, -10), Vector2(18, -2), Color(0.42, 0.27, 0.14), 7.0)
	# 불꽃: 바깥 주황, 안쪽 노랑. 높이가 조금씩 흔들린다
	var f := 1.0 + 0.15 * sin(_time * TAU * flicker_hz) + 0.08 * sin(_time * TAU * flicker_hz * 2.3)
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -8), Vector2(0, -8 - 34 * f), Vector2(12, -8)]), Color(0.95, 0.45, 0.1))
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -8), Vector2(0, -8 - 20 * f), Vector2(6, -8)]), Color(1.0, 0.85, 0.3))
