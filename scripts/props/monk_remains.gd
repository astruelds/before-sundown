@tool
class_name MonkRemains
extends Interactable
## 봉인의 방, 수도사의 유골 (임시 그림, docs/story.md 5장). G = 품에 안은 첫 성물을 얻는다. 한 번뿐.
## 무엇이 나오는지는 얻는 순간 손에 든 것과 같은 종류 (data/loot.json caches.ch5_seal_chamber.match_hand).
## 뒤쪽 벽화(SealMural)를 먼저 읽어야 한다. 순서: 설명 한 줄 → 성물이 빛남 → 손에 든다 (들고 있던 것은 등이 비었으면 등, 아니면 가방) → 수도사의 일지.
## 위치 = 유골 발밑 가운데.

signal finished

const FLAG := "ch5_first_relic"
const CACHE := "ch5_seal_chamber"
const DIARY := "monk_diary_cave"

## 성물이 빛나는 시간 (초, 시험값)
@export var shine_s: float = 1.4

var _shine: float = 0.0


func _init() -> void:
	kind = "npc"
	label_key = "PROMPT_LOOK"
	prompt_offset = Vector2(0, -92)


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	if _taken():
		enabled = false
	# 유골이 앉은 돌단: 겹쳐 서지 않게 막는다
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var rect := RectangleShape2D.new()
	rect.size = Vector2(72, 26)
	var cs := CollisionShape2D.new()
	cs.shape = rect
	cs.position = Vector2(0, -11)
	body.add_child(cs)
	add_child(body)


func _taken() -> bool:
	return GameState.flags.has(FLAG)


func _on_interact(player: Player) -> void:
	if not SealMural.is_read():  # 벽화를 읽기 전에는 성물이 빛나지 않는다
		DialogBox.play(get_tree(), "ch5_seal_not_yet")
		return
	enabled = false
	player.pose = "climb"  # 장면 동안 못 움직이고 공격도 못 한다
	player.velocity = Vector2.ZERO
	DialogBox.play(get_tree(), "ch5_seal_remains", _light_up.bind(player))


func _light_up(player: Player) -> void:
	SfxCue.play(get_parent(), global_position, "relic_glow")  # 낮은 울림
	ParticleFx.burst(get_parent(), global_position + Vector2(0, -38), "relic_glow")
	var t := create_tween()
	t.tween_method(func(v: float):
		_shine = v
		queue_redraw(), 0.0, 1.0, shine_s)
	await t.finished
	var id := give()
	SfxCue.play(get_parent() as Node2D, global_position, "first_relic")
	Toast.say(get_tree(), tr("TOAST_FIRST_RELIC").replace("{name}", GameData.item_name(id)))
	create_tween().tween_method(func(v: float):
		_shine = v
		queue_redraw(), 1.0, 0.0, 0.8)
	await get_tree().create_timer(1.0, false).timeout
	DialogBox.play(get_tree(), "ch5_seal_relic", func():
		GameState.add_readable(DIARY)
		ReadablePopup.find(get_tree()).open(DIARY, _finish.bind(player)))


## 첫 성물을 손에 든다. 얻은 것의 id를 돌려준다
func give() -> String:
	var id := GameData.matched_gear(CACHE, str(GameState.hand_gear().get("id", "")))
	var entry := {"id": id, "count": 1, "quality": "normal", "appraised": true}
	GameState.flags[FLAG] = id
	GameState.bag.append(entry)
	GameState.equip_from_bag(entry)
	return id


func _finish(player: Player) -> void:
	player.pose = ""
	player.queue_redraw()
	Toast.say(get_tree(), tr("TOAST_RELIC_RULE"))
	finished.emit()


func _draw() -> void:
	var line := Color(0.13, 0.11, 0.1)
	var robe := Color(0.36, 0.29, 0.23)
	var bone := Color(0.82, 0.77, 0.66)
	# 돌단
	draw_rect(Rect2(-38, -22, 76, 24), Color(0.42, 0.38, 0.35))
	draw_rect(Rect2(-38, -22, 76, 12), Color(0.54, 0.49, 0.45))
	draw_rect(Rect2(-38, -22, 76, 24), line, false, 2.0)
	draw_set_transform(Vector2(0, -14))  # 단 위에 앉은 유골
	# 벽에 기대앉은 수도복
	draw_colored_polygon(PackedVector2Array([Vector2(-26, 0), Vector2(-17, -38), Vector2(-8, -46), Vector2(8, -46), Vector2(17, -38), Vector2(26, 0)]), line)
	draw_colored_polygon(PackedVector2Array([Vector2(-23, -2), Vector2(-15, -37), Vector2(-7, -44), Vector2(7, -44), Vector2(15, -37), Vector2(23, -2)]), robe)
	draw_circle(Vector2(0, -52), 11, line)
	draw_circle(Vector2(0, -52), 9.5, bone)
	draw_circle(Vector2(-3.5, -52), 2.4, line)
	draw_circle(Vector2(3.5, -52), 2.4, line)
	if Engine.is_editor_hint() or not _taken():
		# 품에 안은 것 (천에 싸여 종류는 아직 모른다)
		if _shine > 0.0:
			for i in 4:
				draw_circle(Vector2(0, -24), (14.0 + 14.0 * i) * (0.5 + 0.5 * _shine), Color(1.0, 0.82, 0.4, 0.22 * _shine * (0.8 + 0.2 * sin(Time.get_ticks_msec() / 130.0))))
		draw_line(Vector2(-16, -10), Vector2(16, -38), line, 12.0)
		draw_line(Vector2(-15, -11), Vector2(15, -37), Color(0.66, 0.62, 0.52).lerp(Color.WHITE, _shine), 8.0)
	# 앞으로 모은 팔뼈
	draw_line(Vector2(-15, -30), Vector2(3, -20), bone, 3.5)
	draw_line(Vector2(15, -26), Vector2(-3, -18), bone, 3.5)
