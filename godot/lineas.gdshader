shader_type spatial;
// skin de lineas: del cuerpo solo quedan sus contornos, trazados con luz. Se dibuja antes que los hologramas, para que la terminal se lea igual. lleno: 1 cuerpo real, 0 puras lineas
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
uniform sampler2D hondo : hint_depth_texture, filter_nearest, repeat_disable; uniform vec4 rasgo[6]; uniform vec4 pecho = vec4(0.0); uniform sampler2D foto : hint_screen_texture, filter_linear, repeat_disable;
uniform float lleno = 1.0; uniform float energia = 0.0; uniform float oye = 0.0; uniform float onda = 9.0; uniform vec2 gema = vec2(0.5, 0.2);
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
float az(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float lu(vec2 p) { return pow(clamp(dot(textureLod(foto, p, 0.0).rgb, vec3(0.30, 0.59, 0.11)), 0.0, 1.0), 0.30); }
vec3 color(float n) { return n < 0.5 ? vec3(0.0, 0.78, 0.16) : vec3(1.0, 0.025, 0.045); }
float le(vec2 p, mat4 ip) { vec4 v = ip * vec4(p * 2.0 - 1.0, textureLod(hondo, p, 0.0).r, 1.0); return min(-v.z / max(v.w, 0.00001), 40.0); }
vec3 azar(vec2 q) {      // verde o rojo al azar: cada pedazo de linea escoge el suyo y lo cambia a su propio ritmo
	vec2 u = q * 15.0; vec2 c = floor(u); float m = 9.0; vec2 id = c;
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) { vec2 o = c + vec2(float(x), float(y)); vec2 v = o + vec2(az(o), az(o + 37.3)) - u; float d = dot(v, v); if (d < m) { m = d; id = o; } } }
	float t = TIME / mix(0.9, 4.2, az(id + 11.7)) + az(id + 5.1) * 50.0; float k = floor(t); float f = fract(t) * mix(0.9, 4.2, az(id + 11.7)); vec3 a = color(az(id * 1.37 + mod(k - 1.0, 512.0) * 0.731)); vec3 b = color(az(id * 1.37 + mod(k, 512.0) * 0.731));
	return b * (1.0 + 0.9 * exp(-f * 7.0) * step(0.01, distance(a, b))); }      // al cambiar da un destello
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE; float asp = px.y / px.x; vec2 p = vec2(SCREEN_UV.x * asp, 1.0 - SCREEN_UV.y); vec3 real = textureLod(foto, SCREEN_UV, 0.0).rgb;
	vec2 o = px * 1.15; float a = lu(SCREEN_UV + vec2(-o.x, -o.y)); float b = lu(SCREEN_UV + vec2(o.x, -o.y)); float c = lu(SCREEN_UV + vec2(-o.x, o.y)); float d = lu(SCREEN_UV + o); float bo = length(vec2(a - d, b - c)); float li = smoothstep(0.09, 0.34, bo); float cu = smoothstep(0.10, 0.25, (a + b + c + d) * 0.25);
	float rg = length(p - vec2(gema.x * asp, 1.0 - gema.y)); float pulso = pow(0.5 + 0.5 * sin(rg * 15.0 - TIME * 3.2), 10.0); float ola = exp(-pow((rg - onda * 0.42) / 0.035, 2.0)) * smoothstep(2.4, 1.2, onda);      // la energia sale de la gema y corre por las lineas
	vec3 t = mix(azar(p - vec2(gema.x * asp, 1.0 - gema.y)), vec3(0.05, 1.0, 0.25), oye);
	float bl = 0.0; if (bo > 0.05) {      // lo que te hace reconocerlo siempre va en blanco: contorno, ojos, nariz, boca, gema y el logo del pecho
		vec2 w = px * 3.2; float z0 = le(SCREEN_UV, INV_PROJECTION_MATRIX); float zx = le(SCREEN_UV + vec2(w.x, 0.0), INV_PROJECTION_MATRIX) + le(SCREEN_UV - vec2(w.x, 0.0), INV_PROJECTION_MATRIX) - 2.0 * z0; float zy = le(SCREEN_UV + vec2(0.0, w.y), INV_PROJECTION_MATRIX) + le(SCREEN_UV - vec2(0.0, w.y), INV_PROJECTION_MATRIX) - 2.0 * z0; bl = smoothstep(0.045, 0.10, max(abs(zx), abs(zy)));
		for (int i = 0; i < 6; i++) { vec2 q = (p - vec2(rasgo[i].x * asp, 1.0 - rasgo[i].y)) / max(rasgo[i].zw, vec2(0.0001)); bl = max(bl, 1.0 - smoothstep(0.85, 1.0, length(q))); }
		bl = max(bl, (1.0 - smoothstep(0.95, 1.0, length(p - vec2(pecho.x * asp, 1.0 - pecho.y)) / max(pecho.z, 0.0001))) * pecho.w); }
	t = mix(t, vec3(0.90, 0.94, 1.0) * 1.15, bl); vec3 z = t * (li * (0.60 + pulso * (0.35 + 1.5 * energia) + 2.2 * ola) + cu * 0.020 * ola) + vec3(1.0, 0.9, 0.7) * li * ola * 0.7;
	if (lleno > 0.0) {      // al cambiar de skin, el cuerpo se deshace o se llena por celdas
		vec2 r = vec2(1.0, 1.7320508); vec2 h = p * 46.0; vec2 e = mod(h, r) - r * 0.5; vec2 f = mod(h - r * 0.5, r) - r * 0.5; vec2 g = dot(e, e) < dot(f, f) ? e : f; vec2 id = (h - g) / 46.0; float he = max(abs(g.x), dot(abs(g), vec2(0.5, 0.8660254)));
		float k = clamp((-0.20 + 1.45 * lleno - id.y - az(floor(id * 200.0)) * 0.10) / 0.09, 0.0, 1.0); float den = 1.0 - smoothstep(k * 0.56 - 0.03, k * 0.56, he); float orilla = exp(-abs(he - k * 0.53) * 26.0) * smoothstep(0.0, 0.1, k) * (1.0 - smoothstep(0.75, 1.0, k)); z = mix(z, real, den) + mix(t, vec3(1.0), 0.4) * orilla * cu * 1.2; }
	ALBEDO = z; ALPHA = 1.0;
}
