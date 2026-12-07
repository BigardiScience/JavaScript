shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float percurso = 0.0;

void fragment() {
	vec2 p = (floor(UV * 56.0) + 0.5) / 28.0 - 1.0;
	float a = atan(p.y, p.x);
	float r = length(p) + 0.021 * sin(8.0 * a + percurso * 4.0);
	float banda = smoothstep(0.56, 0.63, r) * (1.0 - smoothstep(0.95, 1.0, r));
	float crista = 1.0 - smoothstep(0.035, 0.14, abs(r - 0.80));
	float pulso = smoothstep(0.30, 0.90, sin(a * 3.0 - percurso * 4.0));
	ALBEDO = mix(vec3(0.092, 0.012, 0.15), vec3(0.74, 0.14, 0.98), crista);
	ALBEDO = mix(ALBEDO, vec3(0.99, 0.73, 1.0), crista * pulso * 0.85);
	ALPHA = banda;
}
