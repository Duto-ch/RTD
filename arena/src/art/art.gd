class_name Art
## 그림 꺼내 쓰는 곳. 캐릭터 그림에서 천으로 표시된 칸만 구단 색으로 칠한다
const DOT := 0.75                    # 시뮬 1 = 전장 도트 0.75 (1080p 에서 도트 하나 = 4px)
static var J: Dictionary = _json("res://assets/chars/chars.json")
static var F: Dictionary = _json("res://assets/fx/fx.json")
static var _shader: Shader = load("res://src/art/char.gdshader")
static var _sharp := ShaderMaterial.new()
static var _tex := {}

static func _json(p: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(p))
static func tex(p: String) -> Texture2D:
	if not _tex.has(p): _tex[p] = load("res://assets/%s.png" % p)
	return _tex[p]
static func icon(n: String) -> Texture2D: return tex("icons/" + n)

static func mat(club: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = _shader; m.set_shader_parameter("cloth", Color(J.cloth[club])); return m

## 도트 그림을 정수가 아닌 배율로 놓아도 칸 크기가 고르게 보이도록 (경계만 살짝 섞는다)
static func sharp(c: CanvasItem) -> void:
	_sharp.shader = load("res://src/art/sharp.gdshader"); c.material = _sharp; c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

static func club_color(club: String, i := 1) -> Color: return Color(J.club[club][i])

## 정지 그림 한 장 (메뉴용). frame 이름은 chars.json 의 frames
static func still(cls: String, club: String, frame := "idle0") -> Sprite2D:
	var s := Sprite2D.new(); s.texture = tex("chars/" + cls); s.hframes = J.frames.size(); s.frame = J.frames.find(frame); s.material = mat(club); return s
