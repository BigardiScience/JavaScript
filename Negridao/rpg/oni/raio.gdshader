shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float vida = 0.0;
uniform bool aviso = false;

void fragment() {
	float x = floor(UV.x * 64.0) / 64.0;
	float desvio = sin(x * 43.0) * cos(x * 21.0) * sin(x * PI) * 0.18;
	float d = abs(UV.y * 2.0 - 1.0 - desvio);
	float miolo = 1.0 - smoothstep(0.04, 0.20, d);
	float corpo = 1.0 - smoothstep(0.30, 0.60, d);
	ALBEDO = mix(vec3(0.042, 0.007, 0.08), vec3(0.50, 0.06, 0.95), corpo);
	ALBEDO = mix(ALBEDO, vec3(0.95, 0.62, 1.0), miolo);
	ALPHA = (1.0 - smoothstep(0.70, 0.98, d)) * (1.0 - vida);
	if (aviso) {
		ALBEDO = vec3(0.77, 0.2, 1.0);
		ALPHA = (0.45 + vida * 0.45) * (1.0 - smoothstep(0.2, 0.75, abs(UV.y * 2.0 - 1.0)));
	}
}
