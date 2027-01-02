#version 300 es
// el skin de lineas de Jadetron, llevado al celular
precision highp float; precision highp sampler2D;
uniform sampler2D foto; uniform sampler2D hondo; uniform vec2 tam; uniform vec2 cerca_lejos; uniform vec4 rasgo[6]; uniform vec2 gema; uniform float energia; uniform float onda; uniform float tiempo; uniform float mexico; uniform float oye; uniform float lleno;
in vec2 st; out vec4 sale;
float az(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float lu(vec2 p) { return texture(foto, p).r; }
vec3 color(float n) { return mix(n < 0.5 ? vec3(1.0, 0.78, 0.06) : vec3(1.0, 0.52, 0.02), n < 0.5 ? vec3(0.0, 0.78, 0.16) : vec3(1.0, 0.025, 0.045), mexico); }
float le(vec2 p) { float z = texture(hondo, p).r * 2.0 - 1.0; return 2.0 * cerca_lejos.x * cerca_lejos.y / (cerca_lejos.y + cerca_lejos.x - z * (cerca_lejos.y - cerca_lejos.x)); }
vec3 azar(vec2 q) {
	vec2 u = q * 15.0; vec2 c = floor(u); float m = 9.0; vec2 id = c;
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) { vec2 o = c + vec2(float(x), float(y)); vec2 v = o + vec2(az(o), az(o + 37.3)) - u; float d = dot(v, v); if (d < m) { m = d; id = o; } } }
	float s = mix(0.9, 4.2, az(id + 11.7)); float t = tiempo / s + az(id + 5.1) * 50.0; float k = floor(t); float f = fract(t) * s; vec3 a = color(az(id * 1.37 + mod(k - 1.0, 512.0) * 0.731)); vec3 b = color(az(id * 1.37 + mod(k, 512.0) * 0.731));
	return b * (1.0 + 0.9 * exp(-f * 7.0) * step(0.01, distance(a, b))); }
void main() {
	if (lleno > 0.5) { sale = vec4(texture(foto, st).rgb, 1.0); return; }
	vec2 px = 1.0 / tam; float asp = tam.x / tam.y; vec2 p = vec2(st.x * asp, st.y); vec2 o = px * 1.15;
	float a = lu(st + vec2(-o.x, o.y)); float b = lu(st + o); float c = lu(st - o); float d = lu(st + vec2(o.x, -o.y)); float bo = length(vec2(a - d, b - c));
	if (bo < 0.05) { sale = vec4(0.0, 0.0, 0.0, 1.0); return; }
	float li = smoothstep(0.09, 0.34, bo); vec2 pg = p - vec2(gema.x * asp, gema.y); float rg = length(pg); float pulso = pow(0.5 + 0.5 * sin(rg * 15.0 - tiempo * 3.2), 10.0); float ola = exp(-pow((rg - onda * 0.42) / 0.035, 2.0)) * smoothstep(2.4, 1.2, onda);
	vec2 w = px * 3.2; float z0 = le(st) * 2.0; float zx = le(st + vec2(w.x, 0.0)) + le(st - vec2(w.x, 0.0)) - z0; float zy = le(st + vec2(0.0, w.y)) + le(st - vec2(0.0, w.y)) - z0; float bl = smoothstep(0.045, 0.10, max(abs(zx), abs(zy)));
	for (int i = 0; i < 6; i++) { vec2 q = (p - vec2(rasgo[i].x * asp, rasgo[i].y)) / max(rasgo[i].zw, vec2(0.0001)); bl = max(bl, 1.0 - smoothstep(0.85, 1.0, length(q))); }
	vec3 t = mix(mix(azar(pg), vec3(0.05, 1.0, 0.25), oye), mix(vec3(1.0, 0.93, 0.66), vec3(0.90, 0.94, 1.0), mexico) * 1.15, bl);
	vec3 z = t * li * (0.60 + pulso * (0.35 + 1.5 * energia) + 2.2 * ola) + vec3(1.0, 0.9, 0.7) * li * ola * 0.7; sale = vec4(pow(clamp(z, 0.0, 1.0), vec3(1.0 / 2.2)), 1.0);
}
