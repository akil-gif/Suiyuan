shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
void vertex() {
	float alt = 1.0 - UV.y;
	VERTEX.x += alt * (3.4 + sin(TIME * 0.6 - alt * 7.0) * 1.7);
}
void fragment() {
	float h = clamp(UV.y,0.,1.);
	float cloud = (sin(56.5487*UV.x + sin(UV.y*26.0 + TIME*3.3)) + 1.5) * 0.28;
	float fresnel = 1.0 - abs(dot(VIEW, NORMAL));
	ALBEDO = vec3(.24,.59,.95) + vec3(.34,.24,.1)*cloud;
	ALPHA = h*h*(.41+cloud) * (1.-.7*fresnel);
}
