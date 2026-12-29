class_name WaterwaySound
extends Node
## 9장 수로의 소리 (data/player.json deep_water.sewer). 음악은 없고 물소리만 난다. 물길 소리는 PlayerWater, 폭포 소리는 WaterFall이 낸다.
##   - 보스전: 음악(BossMusic)을 켜고 모래받이 폭포 소리는 그 밑에 깔리게 줄인다. 2단계에서 물이 차오를수록 커진다
##   - 보스를 쓰러뜨리거나 테오가 쓰러지면 음악을 끄고 물소리만 남는다
## 물방울과 지하 울림은 Ambience가 맡는다 (sfx_cues.json ambience의 cave)

var pool: DrainPool
var weir: WaterFall
var player: Player
var music: BossMusic


static func _rule() -> Dictionary:
	return GameData.player.get("deep_water", {}).get("sewer", {})


func _ready() -> void:
	music = BossMusic.new()
	add_child(music)


func _process(delta: float) -> void:
	var want := pool.level * float(_rule().get("rise_db", 6))
	if music.is_on():
		want += float(_rule().get("under_music_db", -8))
	weir.extra_db = move_toward(weir.extra_db, want, delta * 12.0)
