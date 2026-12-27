shader_type canvas_item;
// 도트 경계만 화면 한 칸 너비로 섞는다 — 정수가 아닌 배율에서도 도트 크기가 고르다 (텍스처 필터는 linear)
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE - 0.5; vec2 i = floor(p);
	COLOR = texture(TEXTURE, (i + 0.5 + clamp((p - i - 0.5) / fwidth(p) + 0.5, 0.0, 1.0)) * TEXTURE_PIXEL_SIZE);
}
