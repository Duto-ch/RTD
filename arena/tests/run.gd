extends Node
## 검사·촬영 스크립트를 자동 로드가 끝난 뒤에 돌린다. 첫 인자 = tests/ 안의 이름
func _ready() -> void:
	var n := Node.new(); n.set_script(load("res://tests/%s.gd" % OS.get_cmdline_user_args()[0])); add_child.call_deferred(n)

## 촬영 도우미: 기다리는 동안은 그리지 않고(소프트웨어 렌더라 느리다) 찍기 직전 다섯 장만 그린다. view.sh 의 --fixed-fps 60 이 있어야 하고, GPU 입자를 쓰게 되면 빼야 한다
static func shoot(n: Node, sec: float, path: String) -> void:
	RenderingServer.render_loop_enabled = false; await n.get_tree().create_timer(sec).timeout; RenderingServer.render_loop_enabled = true
	for i in 5: await n.get_tree().process_frame
	await RenderingServer.frame_post_draw; n.get_viewport().get_texture().get_image().save_png(path)
