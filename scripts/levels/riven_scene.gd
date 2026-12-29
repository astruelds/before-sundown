class_name RivenScene
extends StoryScene
## 9장 리벤 이야기 장면의 바탕: 맵(Riven)에서 테오와 일행을 가져온다. 장면은 _run()에 순서대로 적는다.

var level: Riven


func _ready() -> void:
	player = level.player
	world = level.world
	_run()


func _run() -> void:
	pass


## 일행을 이야기 자리에 세운다
func stand(teo: Vector2, bram: Vector2, pip: Vector2) -> void:
	player.global_position = teo
	level.bram.following = false
	level.pip.following = false
	level.bram.place(bram)
	level.pip.place(pip)


func follow_again() -> void:
	player.aim_override = Vector2.ZERO
	level.bram.following = true
	level.pip.following = true
	unlock()
	done()
