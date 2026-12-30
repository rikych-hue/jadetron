shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// 0 fondo con cuadricula, 1 texto, 2 marco al frente, 3 haz de luz
uniform int capa = 0; uniform sampler2D letras : filter_linear_mipmap_anisotropic, repeat_disable; uniform float abre = 1.0; uniform float video = 0.0; uniform float asp = 1.78; uniform sampler2D imagen : filter_linear_mipmap_anisotropic, repeat_disable; uniform float fuerza = 1.0;
float az(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float lin(float d, float w) { float f = fwidth(d); return 1.0 - smoothstep(w, w + f, abs(d)); }
void fragment() {
	vec2 u = UV; float ti = 0.93 + 0.07 * sin(TIME * 31.0) * sin(TIME * 7.3); vec3 oro = vec3(1.0, 0.60, 0.16); vec3 c = vec3(0.0);
	if (capa == 3) { float h = 0.55 + 0.45 * sin(UV.y * 60.0 + sin(UV.x * 6.0 - TIME * 3.0)); float po = smoothstep(0.985, 1.0, az(floor(vec2(UV.x * 60.0 - TIME * 9.0, UV.y * 50.0)))); c = oro * (COLOR.a * (0.055 + 0.050 * h) + po * 0.35 * COLOR.a) * ti * (video > 0.5 ? 0.45 : 1.0) * smoothstep(0.0, 0.30, UV.x + 0.06); ALBEDO = c * fuerza * abre; ALPHA = 1.0; }
	else {
		if (abs(u.y - 0.5) > 0.5 * abre + 0.001) { discard; } vec2 b = min(u, 1.0 - u) * vec2(1.39, 1.0); float bo = min(b.x, b.y); float ba = 0.80 + 0.20 * sin(u.y * 720.0); float ola = exp(-pow((fract(u.y - TIME * 0.13) - 0.5) / 0.03, 2.0));
		if (capa == 0) { vec2 g = u * vec2(20.0, 14.4); float cu = max(lin(fract(g.x) - 0.5, 0.004), lin(fract(g.y) - 0.5, 0.004)); c = oro * (video > 0.5 ? 0.35 : 1.0) * (0.050 + 0.045 * cu + 0.10 * exp(-bo * 26.0) + 0.05 * ola) * ba; }
		else if (capa == 1) { float gl = step(0.996, az(vec2(floor(u.y * 40.0), floor(TIME * 9.0)))) * 0.012; vec4 t = texture(letras, u + vec2(gl, 0.0)); vec3 k = t.rgb * t.a; c = k * (1.25 + 0.5 * ola) * mix(1.0, ba, 0.45); if (video > 0.5 && u.y > 0.137 && u.y < 0.888 && u.x > 0.02 && u.x < 0.98) { vec2 q = vec2((u.x - 0.02) / 0.96, (u.y - 0.137) / 0.751) - 0.5; float ma = 1.777; q *= asp > ma ? vec2(1.0, asp / ma) : vec2(ma / asp, 1.0); if (abs(q.x) < 0.5 && abs(q.y) < 0.5) { c = pow(texture(imagen, q + 0.5).rgb, vec3(2.3)) * (video > 1.5 ? 1.35 : 0.92) * mix(1.0, ba, video > 1.5 ? 0.0 : 0.25); } } }
		else { float m = lin(bo - 0.012, 0.0028); float es = step(b.x, 0.16) * step(b.y, 0.16); float lado = lin(bo - 0.030, 0.0016) * step(0.35, u.x) * step(u.x, 0.65); c = oro * (m * mix(0.30, 1.5, es) + lado * 0.8); }
		ALBEDO = c * ti * fuerza; ALPHA = 1.0; }
}
