shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_always, shadows_disabled;
// ventana de luz de la gema. 0 vidrio curvo, 1 texto o imagen, 2 marco de grecas al frente, 3 haz de luz
uniform int capa = 0; uniform float oye = 0.0; uniform float voz = 0.0; uniform sampler2D letras : filter_linear_mipmap_anisotropic, repeat_disable; uniform float abre = 1.0; uniform float paso = 60.0; uniform float cierra = 0.0; uniform float video = 0.0; uniform float asp = 1.78; uniform sampler2D imagen : filter_linear_mipmap_anisotropic, repeat_disable; uniform float fuerza = 1.0;
float po(float x, float n) { return pow(max(x, 1e-4), n); }
float cua(float x) { return x * x; }
float az(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float lin(float d, float w) { float f = fwidth(d); return 1.0 - smoothstep(w, w + f, abs(d)); }
float ru(float x, float s) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(az(vec2(i, s)), az(vec2(i + 1.0, s)), f); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = b - a; return length(p - a - q * clamp(dot(p - a, q) / dot(q, q), 0.0, 1.0)); }
float greca(vec2 q) {      // xicalcoliuhqui: escalera y gancho
	vec2 v[11] = vec2[](vec2(0.0, 0.0), vec2(0.0, 0.33), vec2(0.33, 0.33), vec2(0.33, 0.66), vec2(0.66, 0.66), vec2(0.66, 1.0), vec2(1.0, 1.0), vec2(1.0, 0.08), vec2(0.52, 0.08), vec2(0.52, 0.40), vec2(0.76, 0.40));
	float d = 10.0; for (int i = 0; i < 10; i++) { d = min(d, seg(q, v[i], v[i + 1])); } return d; }
float hexa(vec2 p) { vec2 r = vec2(1.0, 1.732); vec2 a = mod(p, r) - r * 0.5; vec2 b = mod(p - r * 0.5, r) - r * 0.5; vec2 g = dot(a, a) < dot(b, b) ? a : b; g = abs(g); return 0.5 - max(g.x, dot(g, vec2(0.5, 0.866))); }
// el laser recorre 22 franjas (sube y baja); cada celda hexagonal nace cuando el la toca, se abre y se enfria. x: hace cuanto la toco, y: distancia a su orilla viva, z: si ya hay vidrio
float franja(vec2 u) { float x = clamp(u.x, 0.0, 0.9999) * 22.0; float i = floor(x); return i + (mod(i, 2.0) > 0.5 ? 1.0 - clamp(u.y, 0.0, 1.0) : clamp(u.y, 0.0, 1.0)); }
vec3 celda(vec2 u, float ps, float ci) { vec2 p = u * vec2(1.78, 1.0) * 21.0; vec2 r = vec2(1.0, 1.732); vec2 a = mod(p, r) - r * 0.5; vec2 b = mod(p - r * 0.5, r) - r * 0.5; vec2 g = dot(a, a) < dot(b, b) ? a : b; vec2 ce = p - g; g = abs(g); float bo = 0.5 - max(g.x, dot(g, vec2(0.5, 0.866)));
	float d = ps - franja(ce / 21.0 / vec2(1.78, 1.0)) - fract(sin(dot(floor(ce * 2.0 + 0.5), vec2(12.99, 78.23))) * 43758.5) * 1.1; float t = smoothstep(0.0, 1.0, d * 0.55); if (ci > 0.5) { t = 1.0 - t; } float o = bo - 0.5 * (1.0 - t); return vec3(d, o, o > 0.0 && t > 0.0 ? 1.0 : 0.0); }
void vertex() { if (capa < 3) { vec2 n = UV * 2.0 - 1.0; vec2 k = 1.0 - n * n; VERTEX.z += 0.030 * k.x + 0.020 * k.y; VERTEX.x *= 1.0 + 0.006 * k.y; VERTEX.y *= 1.0 + 0.009 * k.x; } }      // abombado hacia afuera, como tele antigua
void fragment() {
	vec2 u = UV; float ti = 0.97 + 0.03 * sin(TIME * 23.0) * sin(TIME * 5.3); vec3 oro = mix(vec3(1.0, 0.58, 0.14), vec3(0.05, 0.95, 0.30), oye); vec3 cla = mix(vec3(1.0, 0.86, 0.55), vec3(0.60, 1.0, 0.70), oye); vec3 c = vec3(0.0);
	if (capa == 3 && UV.y > 19.5) { vec2 q = vec2(UV.x, UV.y - 20.0) * 2.0 - 1.0; float r2 = dot(q, q); c = (oro * exp(-r2 * 5.0) + vec3(1.0, 0.95, 0.85) * exp(-r2 * 30.0) * 2.0) * COLOR.r * (1.0 - smoothstep(0.7, 1.0, r2)); ALBEDO = c; ALPHA = 1.0; }      // chispas y punto de contacto
	else if (capa == 3 && UV.y > 9.5) { float q = abs(UV.y - 10.5) * 2.0; float co = fract(UV.x * 6.0 - TIME * 9.0); c = (oro * exp(-q * q * 4.0) * (0.5 + 0.5 * co) + vec3(1.0, 0.95, 0.85) * exp(-q * q * 50.0) * 2.2) * COLOR.r; ALBEDO = c; ALPHA = 1.0; }      // el laser
	else if (capa == 3) {      // rayos finos que nacen en la gema y se deshacen antes de llegar al vidrio
		float x = UV.x; float r = po(ru(UV.y * 26.0 + TIME * 0.25, floor(UV.y)), 5.0) + 0.5 * po(ru(UV.y * 61.0 - TIME * 0.4, 3.0), 7.0); float pu = po(0.5 + 0.5 * sin(x * 16.0 - TIME * 5.0 + ru(UV.y * 26.0, 1.0) * 6.0), 6.0);
		float ca = smoothstep(0.03, 0.30, x) * po(1.0 - x, 1.3); c = oro * (0.012 + r * (0.20 + 0.45 * pu + 0.35 * voz)) * ca + cla * r * pu * ca * 0.10; ALBEDO = c * ti * fuerza * abre; ALPHA = 1.0; }
	else {
		vec2 ug = capa == 0 ? u : (u - 0.5) / 1.24 + 0.5; vec3 tz = celda(ug, paso, cierra); if (tz.z < 0.5) { discard; } float cal = exp(-max(tz.x, 0.0) * (cierra > 0.5 ? 0.2 : 0.55)) * (cierra > 0.5 ? smoothstep(-0.3, 0.4, tz.x) : 1.0);      // cal: recien tocada sale al rojo vivo y se enfria
		vec2 b = min(u, 1.0 - u) * vec2(1.78, 1.0); float bo = min(b.x, b.y); float ola = exp(-cua((fract(u.y * 0.8 - TIME * 0.10) - 0.5) / 0.035));
		if (capa == 0) {
			vec2 p = u * vec2(1.78, 1.0); float hx = 1.0 - smoothstep(0.02, 0.05, hexa(p * 17.0)); float or_ = exp(-bo * 11.0); float ce = az(floor(p * 17.0) + floor(TIME * 1.5)); float bri = exp(-cua((u.x + u.y * 0.45 - fract(TIME * 0.07) * 2.6 + 0.5) / 0.09));      // brillo que cruza el vidrio
			c = oro * ((0.010 + 0.075 * or_) * (video > 0.5 ? 0.5 : 1.0) + hx * (0.008 + 0.13 * or_ + 0.05 * ola + 0.05 * bri) + step(0.985, ce) * 0.05 * or_ + 0.022 * bri + 0.02 * ola);
			for (int i = 0; i < 3; i++) { float n = float(i); vec2 g = vec2(u.x * (16.0 + n * 9.0) + n * 7.0, u.y * (12.0 + n * 7.0) + TIME * (0.25 + 0.12 * n)); vec2 k = floor(g); float h = az(k + n * 31.0); vec2 o = vec2(az(k + 3.0), az(k + 8.0)) * 0.6 + 0.2; c += cla * step(0.86, h) * exp(-dot(fract(g) - o, fract(g) - o) * 260.0) * (0.10 + 0.25 * abs(sin(TIME * 1.3 + h * 40.0))); } }      // polvo de luz
		else if (capa == 1) {
			vec4 t = texture(letras, u); vec3 k = t.rgb * t.a; vec4 h1 = textureLod(letras, u, 2.6); vec4 h2 = textureLod(letras, u, 4.2); c = k * 1.45 + h1.rgb * h1.a * 0.35 + h2.rgb * h2.a * 0.40;      // letra nitida con halo
			c = mix(c, c * mix(vec3(1.0), vec3(0.45, 1.25, 0.6), 0.6), oye); c *= 1.0 + 0.35 * ola;
			if (video > 0.5 && u.y > 0.137 && u.y < 0.888 && u.x > 0.02 && u.x < 0.98) { vec2 q = vec2((u.x - 0.02) / 0.96, (u.y - 0.137) / 0.751) - 0.5; float ma = 2.275; q *= asp > ma ? vec2(1.0, asp / ma) : vec2(ma / asp, 1.0); if (abs(q.x) < 0.5 && abs(q.y) < 0.5) { c = pow(max(texture(imagen, q + 0.5).rgb, vec3(1e-4)), vec3(2.3)) * (video > 1.5 ? 1.35 : 0.95); } } }
		else {
			float m = lin(bo - 0.010, 0.0016); float es = step(b.x, 0.13) * step(b.y, 0.13); float an = atan(u.y - 0.5, (u.x - 0.5) * 1.78) / 6.2832; float lu = po(0.5 + 0.5 * cos((an - TIME * 0.09) * 12.566), 24.0);      // dos luces recorren el marco
			float al = 0.030; vec2 g = vec2(u.x * 1.78 / al, (u.y < 0.5 ? u.y - 0.017 : 0.983 - u.y) / al); float zo = step(0.0, g.y) * step(g.y, 1.0) * step(0.15, u.x) * step(u.x, 0.85);
			if (zo > 0.5) { vec2 q = vec2(fract(g.x), 1.0 - g.y); q.x = mod(floor(g.x), 2.0) > 0.5 ? 1.0 - q.x : q.x; float d = greca(q); float co = po(0.5 + 0.5 * sin(g.x * 0.35 - TIME * 2.2 * (u.y < 0.5 ? 1.0 : -1.0)), 5.0); c += (oro * (0.55 + 0.6 * voz) + cla * co * 1.3) * (1.0 - smoothstep(0.07, 0.13, d)) * smoothstep(0.15, 0.24, u.x) * smoothstep(0.85, 0.76, u.x); }      // cenefa de grecas
			vec2 e = vec2((u.x - 0.735) / 0.215 * 22.0, (0.112 - u.y) / 0.052);      // medidor de voz
			if (e.x > 0.0 && e.x < 22.0 && e.y > 0.0 && e.y < 1.0) { float i = floor(e.x); float al2 = 0.08 + (0.10 + 0.95 * voz) * ru(TIME * 7.0 + i * 5.3, i) * (1.0 - 0.45 * abs(i - 10.5) / 11.0); c += mix(oro, cla, e.y) * step(0.22, fract(e.x)) * step(e.y, al2) * step(0.25, fract(e.y * 7.0)) * 1.1; } }
		float ond = cierra > 0.5 ? 0.0 : exp(-cua((length((ug - vec2(0.5, 0.32)) * vec2(1.78, 1.0)) - (paso - 24.0) * 0.075) / 0.035)) * step(24.0, paso) * (1.0 - smoothstep(34.0, 44.0, paso));      // al terminar, una onda sale de la gema
		if (capa == 0) { float fil = exp(-max(tz.y, 0.0) * 30.0); c += mix(oro, cla, cal * cal) * cal * (0.07 + 1.0 * fil) + vec3(1.0, 0.97, 0.90) * cua(cal) * fil * 0.8 + oro * ond * (0.10 + 0.9 * exp(-hexa(ug * vec2(1.78, 1.0) * 21.0) * 22.0)); }
		if (capa == 1) { c *= 1.0 + 1.6 * cal + 0.8 * ond; }
		ALBEDO = max(c, vec3(0.0)) * ti * fuerza; ALPHA = 1.0; }
}
