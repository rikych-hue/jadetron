shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
#include "res://cabeza.gdshaderinc"
// Humedad del ojo: refleja las tres cajas de luz
uniform vec3 c0; uniform vec3 c1; uniform mat3 g0; uniform mat3 g1; uniform float giro = 0.0;
varying vec3 loc; varying vec3 wn; varying vec3 wp; varying vec3 cab;
void vertex() { loc = VERTEX; bool izq = VERTEX.x > 0.0; VERTEX = izq ? c0 + g0 * (VERTEX - c0) : c1 + g1 * (VERTEX - c1); NORMAL = izq ? g0 * NORMAL : g1 * NORMAL; cab = VERTEX; VERTEX = gira_cab(VERTEX, 1.0); NORMAL = gira_n(NORMAL, 1.0); wn = NORMAL; wp = VERTEX; }
float caja(vec3 d, vec3 c, float w, float h) { c = normalize(c); if (dot(d, c) < 0.1) { return 0.0; } vec3 u = normalize(cross(vec3(0, 1, 0), c)); vec3 v = cross(c, u); vec2 q = abs(vec2(dot(d, u), dot(d, v)) / dot(d, c)); vec2 m = 1.0 - smoothstep(vec2(w, h) * 0.45, vec2(w, h), q); return m.x * m.y; }
void fragment() {
	vec3 n = normalize(wn); vec3 v = normalize(CAMERA_POSITION_WORLD - wp); vec3 d = reflect(-v, n); float s = sin(giro); float c = cos(giro); d.xz = mat2(vec2(c, -s), vec2(s, c)) * d.xz;
	float f = 0.03 + 0.97 * pow(1.0 - max(dot(n, v), 0.0), 5.0); vec3 h = normalize(cab - (loc.x > 0.0 ? c0 : c1)); float som = smoothstep(0.50, 0.30, h.y);
	float b = caja(d, vec3(-0.50, 0.42, 0.80), 0.30, 0.34) * 1.15 + caja(d, vec3(0.62, 0.05, 0.75), 0.13, 0.40) * 0.22;
	ALBEDO = vec3(1.0, 0.985, 0.96) * (b * (0.75 + f) + f * 0.05) * som;
}
