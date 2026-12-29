class_name RivenGate
extends RivenScene
## 9장 — 닫힌 북문. 경비병 둘이 막고, 늙은 짐꾼이 수로 이야기를 흘린다. 퀘스트 "북쪽 길 찾기"가 시작된다.


func _run() -> void:
	lock()
	var g := level.at(85.5, 6.8)
	player.aim_override = Vector2.UP
	level.bram.following = false
	level.pip.following = false
	move(level.bram, g + Vector2(54, 74), 3.4)
	move(level.pip, g + Vector2(-54, 78), 3.4)
	await move(player, g + Vector2(0, 62), 3.2).finished
	for who: Array in [["Guard1", 28.0], ["Guard2", -28.0]]:  # 창을 엇갈려 막는다
		var n := level.get_node("World/" + str(who[0])) as Node2D
		move(n, n.global_position + Vector2(who[1], 10), 2.0)
	await wait(0.6)
	await talk("ch9_gate")
	player.aim_override = Vector2.DOWN
	move(level.bram, g + Vector2(40, 190), 2.6)
	move(level.pip, g + Vector2(-46, 200), 2.6)
	await move(player, g + Vector2(0, 178), 2.6).finished
	var porter := level.get_node("World/Porter") as TownPerson
	player.aim_override = Vector2.LEFT
	await move(porter, g + Vector2(-86, 160), 1.8).finished
	await talk("ch9_porter")
	follow_again()
