shader_type canvas_item;
// 색 번호 그림(R = 번호*7)을 팔레트로 칠한다. flash = 맞았을 때 하얗게 등
uniform vec4 pal[40] : source_color;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	int i = int(t.r * 255.0 / 7.0 + 0.5);
	COLOR = vec4(mix(pal[i].rgb, flash.rgb, flash.a), t.a);
}
