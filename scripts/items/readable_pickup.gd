class_name ReadablePickup
extends Interactable
## 바닥·상자 위의 읽을거리 (편지·명령서·일지). G로 주우면 바로 팝업으로 읽고, 가방 '읽을거리' 탭에 들어간다.
## 이미 주운 것이면 나타나지 않는다.

## data/readables.json의 id
@export var readable_id: String = "letter_moon_tower"


func _init() -> void:
	kind = "gear"          # 닿는 거리 1.2m (player.json prompts.world.gear)
	label_key = "PROMPT_READ"
	prompt_offset = Vector2(0, -34)


func _ready() -> void:
	super._ready()
	if readable_id in GameState.readables:
		queue_free()


func _on_interact(_player: Player) -> void:
	GameState.add_readable(readable_id)
	SfxCue.play(get_parent(), global_position, "pickup_readable")
	ParticleFx.burst(get_parent(), global_position + Vector2(0, -8), "pickup_glint")
	enabled = false
	var popup := ReadablePopup.find(get_tree())
	if popup:
		popup.open(readable_id)
	print("읽을거리 주움: ", readable_id)
	queue_free()


## 임시 그림: 종이 한 장 + 글줄, 천천히 반짝이는 테두리
func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, -6), -0.2)
	draw_rect(Rect2(-9, -7, 18, 14), Color(0.87, 0.8, 0.64))
	for i in 3:
		draw_line(Vector2(-6, -4 + i * 4), Vector2(6 - i * 2, -4 + i * 4), Color(0.4, 0.3, 0.2), 1.0)
	var glow := 0.35 + 0.35 * sin(Time.get_ticks_msec() / 400.0)
	draw_rect(Rect2(-10, -8, 20, 16), Color(0.6, 0.85, 1.0, glow), false, 1.5)
	draw_set_transform(Vector2.ZERO)
