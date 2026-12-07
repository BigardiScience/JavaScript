shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float vida = 0.0;

void fragment() {
	vec2 p = floor((UV * 2.0 - 1.0) * 80.0) / 80.0;
	float ang = atan(p.y, p.x);
	float borda = vida + 0.018 * sin(ang * 14.0) * sin(vida * PI);
	float faixa = borda - length(p);
	float largura = mix(0.08, 0.23, vida);
	float corpo = smoothstep(-0.025, 0.0, faixa) * (1.0 - smoothstep(largura * 0.7, largura, faixa));
	float crista = 1.0 - smoothstep(0.0, 0.044, abs(faixa - 0.024));
	ALBEDO = mix(vec3(0.035, 0.005, 0.057), vec3(0.64, 0.08, 1.0), crista);
	ALPHA = corpo * (1.0 - smoothstep(0.9, 1.0, vida));
}
