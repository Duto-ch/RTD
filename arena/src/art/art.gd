class_name Art
## 그림 꺼내 쓰는 곳. 캐릭터는 색 번호 그림 + 팔레트(외모 + 구단 색)로 칠한다
static var J: Dictionary = _json("res://assets/chars/chars.json")
static var F: Dictionary = _json("res://assets/fx/fx.json")
static var _shader: Shader = load("res://src/art/char.gdshader")
static var _tex := {}

static func _json(p: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(p))
static func tex(p: String) -> Texture2D:
	if not _tex.has(p): _tex[p] = load("res://assets/%s.png" % p)
	return _tex[p]
static func icon(n: String) -> Texture2D: return tex("icons/" + n)

## 외모: 머리·피부·눈 색. 없으면 직업 기본값
static func default_look(cls: String) -> Dictionary:
	var v: PackedStringArray = J.look[cls].split(" "); return {"hair": v[0], "skin": v[1], "eye": v[2]}

static func palette(cls: String, look: Dictionary, club: String) -> PackedColorArray:
	var l := default_look(cls); l.merge(look, true)
	var over := {}
	for g in [["abcd", J.hair[l.hair]], ["som", J.skin[l.skin]], ["ei", J.eye[l.eye]], ["xyz", J.club[club]]]:
		for i in g[0].length(): over[g[0][i]] = g[1][i]
	var out := PackedColorArray()
	for k in J.keys: out.append(Color(over.get(k, J.fix.get(k, "000000"))))
	while out.size() < 40: out.append(Color.BLACK)
	return out

static func mat(cls: String, look: Dictionary, club: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = _shader; m.set_shader_parameter("pal", palette(cls, look, club)); return m

static func club_color(club: String, i := 1) -> Color: return Color(J.club[club][i])

## 정지 그림 한 장 (메뉴용). frame 이름은 chars.json 의 frames
static func still(cls: String, look: Dictionary, club: String, frame := "idle0") -> Sprite2D:
	var s := Sprite2D.new(); s.texture = tex("chars/" + cls); s.hframes = J.frames.size(); s.frame = J.frames.find(frame); s.material = mat(cls, look, club); return s
