extends Node
## NoiseBus — 소리를 망자에게 알리는 "방송국".
## 소리를 낸 쪽: NoiseBus.make_noise(global_position, 8.0)   (8미터까지 들림)
## 듣는 쪽(망자): NoiseBus.noise_made.connect(_on_noise)    (위치와 반지름(픽셀)을 받음)

## 1미터 = 32픽셀. 모든 거리는 미터로 적고 METER를 곱한다.
const METER := 32.0

## 소리가 났다. position = 소리 난 곳, radius = 들리는 거리(픽셀).
signal noise_made(position: Vector2, radius: float)


## 미터로 소리를 낸다. 안에서 픽셀로 바꿔 방송한다.
func make_noise(position: Vector2, radius_m: float) -> void:
	noise_made.emit(position, meters_to_px(radius_m))


## 꾀어내는 소리 (던진 돌 등): 들은 망자가 그 자리로 와서 look_s초 두리번 (보통 소리는 Undead.heard_look_s)
## 방송하는 동안만 lure_look_s에 값이 들어 있다
var lure_look_s: float = 0.0
## 미끼를 던진 자리 (경계 중인 망자가 돌아보는 쪽). 방송하는 동안만
var lure_from: Vector2 = Vector2.INF


func make_lure(position: Vector2, radius_m: float, look_s: float, from: Vector2 = Vector2.INF) -> void:
	lure_look_s = look_s
	lure_from = from
	noise_made.emit(position, meters_to_px(radius_m))
	lure_look_s = 0.0
	lure_from = Vector2.INF


func meters_to_px(meters: float) -> float:
	return meters * METER


func px_to_meters(pixels: float) -> float:
	return pixels / METER
