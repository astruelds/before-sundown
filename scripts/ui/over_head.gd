@tool
class_name OverHead
extends Node2D
## 머리 위 표시 (진행 막대·HP 막대·키 안내)를 그리는 자식 노드. 캐릭터·지붕·나무 등 맵의 어떤 그림보다 늘 위에 보인다 (2026-12-26).
## Y Sort는 발밑이 아래(남쪽)인 것을 나중에 그려서, 물건의 _draw()에 막대를 함께 그리면 남쪽에 선 테오에게 가려진다.
## 그래서 막대만 이 노드에 그리고 z_index(그리는 층)를 아주 높게 둔다.
## 쓰는 법: _ready에서 OverHead.attach(self, _draw_over)  →  func _draw_over(c: CanvasItem): c.draw_rect(...)
## 주인이 queue_redraw()로 다시 그려질 때 함께 다시 그려진다.

## 글자(키 안내)는 attach_text: 밤 시야 어둠(화면 층 5)보다 위 층에 그려 밤에도 또렷하게 읽힌다.

## 그리는 층. 키 안내와 말풍선은 막대보다 한 층 위 (글자가 막대에 가리지 않게)
const Z_BAR := 1000
const Z_TEXT := 1010

## 밤 시야 셰이더(5) 위, HUD(10) 아래의 화면 층
const NIGHT_LAYER := 6

var _painter: Callable
var _host: Node2D = null   # attach_text: 화면 층에 있어서 주인의 자리를 직접 따라간다


static func attach(host: CanvasItem, painter: Callable) -> OverHead:
	var o := OverHead.new()
	o.name = "OverHead"
	o._painter = painter
	o.z_index = Z_BAR
	o.z_as_relative = false  # 주인의 층과 상관없이 늘 이 층
	host.add_child(o)
	host.draw.connect(o.queue_redraw)
	return o


## 밤에도 읽혀야 하는 글자. 그리는 좌표는 attach와 똑같이 주인 기준
static func attach_text(host: Node2D, painter: Callable) -> OverHead:
	var layer := CanvasLayer.new()
	layer.layer = NIGHT_LAYER
	layer.follow_viewport_enabled = true  # 카메라를 따라 맵 좌표로 그린다
	var o := OverHead.new()
	o._painter = painter
	o._host = host
	layer.add_child(o)
	host.add_child(layer)
	host.draw.connect(o.queue_redraw)
	return o


func _process(_delta: float) -> void:
	if _host:
		global_transform = _host.global_transform
		visible = _host.is_visible_in_tree()


func _draw() -> void:
	if _painter.is_valid():
		_painter.call(self)
