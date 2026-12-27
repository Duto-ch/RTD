extends Node
## 헤드리스 도구: godot --headless --path . res://tests/cli.tscn -- test
##               godot --headless --path . res://tests/cli.tscn -- bot <판 수> <casual|skilled|debtor|tipper|gambler> [이자율] [시드]
##               godot --headless --path . res://tests/cli.tscn -- units  (용병마다 기여도)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var code := 0
	match a[0] if a.size() else "test":
		"test": code = Tests.new().run()
		"bot": Bot.report(int(a[1]), a[2], int(a[3]) if a.size() > 3 else 0, int(a[4]) if a.size() > 4 else 1)
		"units": Bot.unit_table()
	get_tree().quit(code)
