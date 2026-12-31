shader_type canvas_item;
// se arma en pantalla: primero lineas de luz, luego el cuerpo real por celdas, de abajo hacia arriba. u: 0 nada, 1 completo
render_mode unshaded;
uniform sampler2D foto : hint_screen_texture, filter_linear, repeat_disable;
uniform float u = 0.0; uniform float solo = 0.0; uniform vec3 tono : source_color = vec3(1.0, 0.62, 0.18);
float az(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float lu(vec2 p) { return sqrt(dot(textureLod(foto, p, 0.0).rgb, vec3(0.30, 0.59, 0.11))); }
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE; vec2 p = vec2(SCREEN_UV.x * px.y / px.x, 1.0 - SCREEN_UV.y); vec3 real = textureLod(foto, SCREEN_UV, 0.0).rgb;
	vec2 r = vec2(1.0, 1.7320508); vec2 h = p * 46.0; vec2 a = mod(h, r) - r * 0.5; vec2 b = mod(h - r * 0.5, r) - r * 0.5; vec2 g = dot(a, a) < dot(b, b) ? a : b; vec2 id = (h - g) / 46.0; float he = max(abs(g.x), dot(abs(g), vec2(0.5, 0.8660254))); float n = az(floor(id * 200.0));
	float y1 = -0.15 + 1.35 * clamp(u / 0.50, 0.0, 1.0); float y2 = -0.20 + 1.45 * clamp((u - 0.30) / 0.66, 0.0, 1.0);
	if (solo > 0.5) { float ys = -0.15 + 1.35 * u; COLOR = vec4(real * smoothstep(0.0, 0.05, ys - p.y - n * 0.07) + tono * smoothstep(0.02, 0.10, lu(SCREEN_UV)) * exp(-abs(p.y - ys) * 90.0) * 1.3 * step(u, 0.98), 1.0); }      // skin de lineas: solo se traza
	else {
	vec2 o = px * 1.4; float dx = lu(SCREEN_UV + vec2(o.x, 0.0)) - lu(SCREEN_UV - vec2(o.x, 0.0)); float dy = lu(SCREEN_UV + vec2(0.0, o.y)) - lu(SCREEN_UV - vec2(0.0, o.y)); float li = smoothstep(0.05, 0.30, length(vec2(dx, dy))); float cu = smoothstep(0.02, 0.10, lu(SCREEN_UV));
	float hay = smoothstep(0.0, 0.05, y1 - p.y - n * 0.07); float barre = 0.75 + 0.25 * sin(p.y * 420.0 - TIME * 9.0); float onda = pow(0.5 + 0.5 * sin(p.y * 16.0 - TIME * 5.0), 12.0);
	vec3 c = tono * (li * (0.85 + 0.9 * onda) + cu * (0.045 + 0.10 * onda) * barre) * hay;      // el plano de luz
	c += tono * cu * exp(-abs(p.y - y1) * 90.0) * 1.3 * step(u, 0.52);
	float k = clamp((y2 - id.y - n * 0.10) / 0.09, 0.0, 1.0); float den = 1.0 - smoothstep(k * 0.56 - 0.03, k * 0.56, he); float orilla = exp(-abs(he - k * 0.53) * 26.0) * smoothstep(0.0, 0.1, k) * (1.0 - smoothstep(0.75, 1.0, k));
	c = mix(c, real, den); c += mix(tono, vec3(1.0, 0.95, 0.82), 0.45) * orilla * (cu * 1.2 + 0.05);      // cada celda crece encendida y deja el cuerpo real
	float ch = az(floor(id * 200.0) + floor(TIME * 7.0)); c += tono * step(0.985, ch) * (1.0 - smoothstep(0.0, 0.20, he)) * smoothstep(0.0, 0.03, id.y - y2) * (1.0 - smoothstep(0.03, 0.22, id.y - y2)) * step(0.30, u) * 1.4;      // chispas que van adelante
	COLOR = vec4(mix(c * smoothstep(0.0, 0.03, u), real, smoothstep(0.96, 1.0, u)), 1.0); }
}
