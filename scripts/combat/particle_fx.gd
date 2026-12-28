class_name ParticleFx
extends RefCounted
## 입자 효과 (흙먼지·불꽃·재·금빛 알갱이·보라 기운·불티). 생김새와 숫자는 모두 data/fx.json "effects".
## CPUParticles2D = 작은 점 여러 개를 뿌려 주는 Godot 노드. 지금은 색 네모 점이고, 그림이 생기면 texture만 넣으면 된다.
##   burst(부모, 자리, 이름)         한 번 터지고 저절로 사라진다
##   attach(주인, 자리, 이름)        계속 나온다. 돌려받은 노드를 fade_out()에 주면 남은 점이 사라진 뒤 없어진다

const DARK_LAYER_GROUP := "fx_above_dark"


static func data() -> Dictionary:
	var gd := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameData")
	return gd.get("fx") if gd else {}


## dir를 주면 그쪽으로 튄다 (안 주면 fx.json의 dir)
static func burst(parent: Node, at: Vector2, id: String, dir: Vector2 = Vector2.ZERO) -> CPUParticles2D:
	var p := _make(parent, at, id, dir)
	if p:
		p.finished.connect(p.queue_free)
	return p


static func attach(host: Node2D, offset: Vector2, id: String) -> CPUParticles2D:
	var p := _make(host, host.to_global(offset), id, Vector2.ZERO)
	if p and p.get_parent() != host:
		var ref: WeakRef = weakref(p)
		host.tree_exiting.connect(func() -> void: fade_out(ref))  # 어둠 위 층에 있으니 주인이 사라지면 함께 끝낸다
	return p


## 계속 나오던 입자를 멈춘다 (이미 떠오른 점은 끝까지 살아 있다). p = 입자 노드 또는 weakref
static func fade_out(p: Variant) -> void:
	var node: Variant = p.get_ref() if p is WeakRef else p
	if not is_instance_valid(node) or not (node as Node).is_inside_tree():
		return
	var particles := node as CPUParticles2D
	particles.emitting = false
	particles.get_tree().create_timer(particles.lifetime, false).timeout.connect(particles.queue_free)


static func _make(parent: Node, at: Vector2, id: String, dir: Vector2) -> CPUParticles2D:
	var e: Dictionary = data().get("effects", {}).get(id, {})
	if e.is_empty() or parent == null or not parent.is_inside_tree():
		return null
	if bool(e.get("flash", false)) and HitFeel.flash_mult() <= 0.0:
		return null  # 설정에서 번쩍임을 껐다
	var p := CPUParticles2D.new()
	p.amount = int(e.get("amount", 8))
	p.lifetime = float(e.get("life_s", 0.5))
	p.one_shot = bool(e.get("once", true))
	p.explosiveness = float(e.get("explosive", 0.9 if p.one_shot else 0.0))
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = _v2(e.get("area_px", [4, 2]))
	p.direction = dir if dir != Vector2.ZERO else _v2(e.get("dir", [0, -1]))
	p.spread = float(e.get("spread_deg", 45))
	var speed := _v2(e.get("speed", [20, 40]))
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = _v2(e.get("gravity", [0, 0]))
	p.damping_min = float(e.get("damping", 0))
	p.damping_max = p.damping_min
	var px := _v2(e.get("size_px", [2, 4]))  # 그림이 없으면 점 하나 = 1픽셀 네모라 배율이 곧 크기
	p.scale_amount_min = px.x
	p.scale_amount_max = px.y
	var colors: Array = e.get("colors", ["#ffffffff", "#ffffffff"])
	var ramp := Gradient.new()  # Gradient = 처음부터 끝까지 이어지는 색 띠
	var last := Color(str(colors[1]))
	ramp.set_color(0, Color(str(colors[0])))
	ramp.set_color(1, Color(last, 0.0))
	ramp.add_point(0.6, last)
	p.color_ramp = ramp
	p.z_index = 0 if bool(e.get("behind", false)) else 5  # 0 = Y Sort대로 몸 뒤에
	var home := above_dark(parent) if bool(e.get("above_dark", false)) else parent
	home.add_child(p)
	p.global_position = at
	p.emitting = true
	return p


## 밤 시야 막(NightVision, 층 5)보다 위에 그리는 층: 밤에도 금빛·보랏빛이 색으로 보인다. 화면을 따라 함께 움직인다
static func above_dark(from: Node) -> Node:
	var tree := from.get_tree()
	var found := tree.get_first_node_in_group(DARK_LAYER_GROUP)
	if found and not found.is_queued_for_deletion():
		return found
	var layer := CanvasLayer.new()
	layer.layer = 6
	layer.follow_viewport_enabled = true
	layer.add_to_group(DARK_LAYER_GROUP)
	(tree.current_scene if tree.current_scene else from).add_child(layer)
	return layer


static func _v2(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))
