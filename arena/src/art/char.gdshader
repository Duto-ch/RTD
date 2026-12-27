shader_type canvas_item;
// 알파 200 인 칸 = 구단 천 (R = 밝기). flash = 맞았을 때 하얗게 등. 도트 경계는 화면 한 칸만큼만 섞어 어떤 배율에서도 고르게 보인다
uniform vec4 cloth : source_color = vec4(0.12, 0.36, 0.38, 1.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
vec4 dye(vec4 c) {
	if (c.a > 0.5 && c.a < 0.95) c = vec4(cloth.rgb * c.r * 2.77, 1.0);
	return vec4(c.rgb * c.a, c.a);
}
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE - 0.5; vec2 i = floor(p + 0.001);
	vec2 f = clamp((p - i - 0.5) / max(fwidth(p), vec2(0.0001)) + 0.5, 0.0, 1.0);
	ivec2 q = ivec2(i);
	vec4 a = mix(dye(texelFetch(TEXTURE, q, 0)), dye(texelFetch(TEXTURE, q + ivec2(1, 0), 0)), f.x);
	vec4 b = mix(dye(texelFetch(TEXTURE, q + ivec2(0, 1), 0)), dye(texelFetch(TEXTURE, q + ivec2(1, 1), 0)), f.x);
	vec4 c = mix(a, b, f.y);
	COLOR = c.a < 0.004 ? vec4(0.0) : vec4(mix(c.rgb / c.a, flash.rgb, flash.a), c.a);
}
