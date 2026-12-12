extends Control
## 0-5 언어 시험 화면. 한국어/English 버튼으로 언어를 바꾸고, 조사가 이름에 맞게 바뀌는지 본다.
## 실행: 이 장면을 열고 F6 (지금 장면 실행).

## 조사 시험에 쓸 이름들 (받침 없음, 받침 있음, 영어)
@export var test_names: Array[String] = ["테오", "브람", "Theo"]

@onready var ko_button: Button = %KoButton
@onready var en_button: Button = %EnButton
@onready var josa_label: Label = %JosaLabel


func _ready() -> void:
	ko_button.pressed.connect(Settings.set_language.bind("ko"))
	en_button.pressed.connect(Settings.set_language.bind("en"))
	Settings.language_changed.connect(_on_language_changed)
	_refresh_josa()


func _on_language_changed(_lang: String) -> void:
	_refresh_josa()


## {name:이/가} 같은 표시는 tr()로 번역한 뒤 TextUtil.fill()로 채워야 해서 코드로 넣는다.
## (그냥 번역 키만 있는 글자는 Label이 저절로 번역한다.)
func _refresh_josa() -> void:
	var lines: PackedStringArray = []
	for who in test_names:
		lines.append(TextUtil.fill(tr("TEST_JOSA_LINE"), who))
		lines.append(TextUtil.fill(tr("TEST_JOSA_CALL"), who))
	josa_label.text = "\n".join(lines)
