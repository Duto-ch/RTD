extends Node
## 지금 플레이 중인 구단과 저장·설정. 저장은 숫자 형(정수/실수)이 바뀌지 않는 store_var 로
const PATH := "user://save.dat"
const CFG := "user://config.cfg"
var c: Career = null
var full := true
var speed := 0

func _ready() -> void:
	var f := ConfigFile.new()
	if f.load(CFG) == OK: Sfx.vol_sfx = f.get_value("a", "sfx", 0.8); Sfx.set_bgm(f.get_value("a", "bgm", 0.6)); full = f.get_value("a", "full", true); speed = f.get_value("a", "speed", 0)
	apply_full()

func apply_full() -> void: if not OS.has_feature("web") and DisplayServer.get_name() != "headless": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
func save_config() -> void:
	var f := ConfigFile.new()
	for k in [["sfx", Sfx.vol_sfx], ["bgm", Sfx.vol_bgm], ["full", full], ["speed", speed]]: f.set_value("a", k[0], k[1])
	f.save(CFG)

func has_save() -> bool: return FileAccess.file_exists(PATH)
func save() -> void:
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f == null: push_warning("저장 실패"); return
	f.store_var({"v": 1, "d": c.d, "seed": c.rng.seed, "state": c.rng.state}); f.close()
	DirAccess.rename_absolute(PATH + ".tmp", PATH)      # 쓰다가 꺼져도 예전 저장이 남게
func load_save() -> bool:
	if not has_save(): return false
	var v: Variant = FileAccess.open(PATH, FileAccess.READ).get_var()
	if not v is Dictionary or not v.has("d") or not v.d.has("roster"): return false
	c = Career.new(); c.d = v.d; c.rng.seed = v.seed; c.rng.state = v.state; return true
func clear_file() -> void: if has_save(): DirAccess.remove_absolute(PATH)
func clear() -> void: c = null; clear_file()
