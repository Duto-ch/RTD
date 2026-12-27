extends Node
## 모든 스크립트가 읽히는지 검사 (고도는 파싱 오류를 실행해야 알려 준다)
func _ready() -> void:
	var bad := 0
	for d in ["src", "src/art", "src/ui", "src/audio", "src/data", "src/battle", "src/meta", "src/screens", "tests"]:
		for f in DirAccess.get_files_at("res://" + d):
			if f.ends_with(".gd"):
				var s: GDScript = load("res://%s/%s" % [d, f])
				if s == null or not s.can_instantiate(): bad += 1; print("읽기 실패 ", d, "/", f)
	print("스크립트 검사: ", "통과" if bad == 0 else "%d개 실패" % bad); get_tree().quit(bad)
