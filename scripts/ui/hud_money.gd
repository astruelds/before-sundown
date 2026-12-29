class_name HudMoney
extends Control
## 가진 돈 (상태창 바로 아래, 2026-12-29 점검판 "은화 자동 줍기"): 동전 그림 + "은화 3 · 동화 5"를 늘 작게 보여 준다.
## 돈이 바뀌면 그 숫자가 잠깐 커지고 "+1"(쓰면 "-1")이 떠오른다. 돈은 GameState.money_copper 하나로 센다 (은화 1 = 동화 10).

const SILVER := Color(0.9, 0.92, 0.98)
const COPPER := Color(0.95, 0.65, 0.35)
const SPENT := Color(0.95, 0.5, 0.45)

## 상태창 아래로 띄운 거리와 상자 크기 (픽셀)
@export var gap: float = 6.0
@export var font_size: int = 18
@export var pad: Vector2 = Vector2(10, 5)
## 숫자가 커졌다 돌아오는 시간과 가장 클 때의 배율
@export var pop_s: float = 0.35
@export var pop_scale: float = 1.4
## "+1"이 떠오르는 시간(초)과 거리(픽셀)
@export var rise_s: float = 0.9
@export var rise_px: float = 26.0
## 이 안에 또 주우면 새로 띄우지 않고 숫자를 더한다 (초)
@export var add_up_s: float = 0.35

var _seen: int = 0
var _pop: Array[float] = [0.0, 0.0]     # 은화, 동화 숫자의 남은 시간
var _floats: Array[Dictionary] = []     # {"slot", "n", "age"}


## "은화 3 · 동화 5" (가방 창도 쓴다)
static func text_now() -> String:
	return "%s · %s" % [_part(0), _part(1)]


static func _part(slot: int) -> String:
	var root := (Engine.get_main_loop() as SceneTree).root
	var n := GameState.get_silver() if slot == 0 else GameState.get_copper_rest()
	return root.tr("HAVE_SILVER" if slot == 0 else "HAVE_COPPER").replace("{n}", str(n))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seen = GameState.money_copper
	var status := get_parent().get_node_or_null("Status") as Control
	if status:
		position = Vector2(status.position.x, status.position.y + status.size.y * status.scale.y + gap)


func _process(delta: float) -> void:
	if GameState.money_copper != _seen:
		_changed(GameState.money_copper - _seen)
		_seen = GameState.money_copper
	for i in 2:
		_pop[i] = maxf(0.0, _pop[i] - delta)
	for f in _floats:
		f["age"] += delta
	_floats = _floats.filter(func(f: Dictionary) -> bool: return f["age"] < rise_s)
	queue_redraw()


## 바뀐 만큼을 은화와 동화로 나눠 띄운다 (동화 13 = 은화 +1, 동화 +3)
func _changed(copper: int) -> void:
	var per := int(GameData.currency.get("copper_per_silver", 10))
	@warning_ignore("integer_division")
	var parts: Array[int] = [copper / per, copper % per]
	for slot in 2:
		if parts[slot] == 0:
			continue
		_pop[slot] = pop_s
		var same := _floats.filter(func(f: Dictionary) -> bool:
			return f["slot"] == slot and f["age"] < add_up_s and signi(f["n"]) == signi(parts[slot]))
		if same.is_empty():
			_floats.append({"slot": slot, "n": parts[slot], "age": 0.0})
		else:
			same[0]["n"] += parts[slot]
			same[0]["age"] = 0.0


func _draw() -> void:
	var font := get_theme_default_font()
	var tall := font_size + pad.y * 2.0
	var x := pad.x
	var spots: Array[Vector2] = []
	var words: Array[String] = [_part(0), _part(1)]
	var wide: Array[float] = []
	for w in words:
		spots.append(Vector2(x, tall / 2.0))
		wide.append(font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		x += 20.0 + wide[-1] + 16.0
	var box := Rect2(0, 0, x - 16.0 + pad.x, tall)
	size = box.size
	# 짙은 남색 상자 + 얇은 금빛 테두리 (UI 공통 모양)
	draw_rect(box, Color(HudStatus.NAVY, 0.7))
	draw_rect(box, Color(0.85, 0.7, 0.4, 0.8), false, 1.0)
	for slot in 2:
		var col := SILVER if slot == 0 else COPPER
		var at := spots[slot]
		draw_circle(at + Vector2(7, 0), 7, col.darkened(0.4))
		draw_circle(at + Vector2(7, 0), 5.5, col)
		var k := 1.0 + (pop_scale - 1.0) * sin(_pop[slot] / pop_s * PI) if _pop[slot] > 0.0 else 1.0
		# 이름은 그대로 두고 뒤의 숫자만 커진다
		var cut := words[slot].rfind(" ") + 1
		var name_w := font.get_string_size(words[slot].left(cut), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		_word(font, words[slot].left(cut), at + Vector2(20.0 + name_w / 2.0, 0), 1.0, col)
		_word(font, words[slot].substr(cut), at + Vector2(20.0 + (name_w + wide[slot]) / 2.0, 0), k, Color.WHITE if k > 1.0 else col)
	for f in _floats:
		var t: float = f["age"] / rise_s
		var n: int = f["n"]
		var c := SPENT if n < 0 else (SILVER if f["slot"] == 0 else COPPER)
		var from := spots[f["slot"]] + Vector2(20.0 + wide[f["slot"]] / 2.0, tall / 2.0 + 14.0 + rise_px)
		_word(font, "%+d" % n, from - Vector2(0, rise_px * (1.0 - (1.0 - t) * (1.0 - t))), 1.2, Color(c, clampf((1.0 - t) * 3.0, 0.0, 1.0)))


## 가운데를 middle에 맞춰 k배로 글자를 쓴다
func _word(font: Font, text: String, middle: Vector2, k: float, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_set_transform(middle, 0.0, Vector2(k, k))
	var at := Vector2(-w / 2.0, font_size * 0.36)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0.05, 0.05, 0.12, col.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
	draw_set_transform(Vector2.ZERO)
