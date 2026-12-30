shader_type spatial;
render_mode sss_mode_skin;
#include "res://cabeza.gdshaderinc"
// Dientes, encias y lengua: humedos y mas oscuros hacia adentro
uniform vec3 boca = vec3(0.0); uniform float diente = 0.0; uniform float frente = 0.6;
varying float fo; varying float le; varying vec3 lo;
vec3 deo(float e) { float y = floor(e / 4096.0); vec2 p = vec2(e - y * 4096.0, y) / 4095.0 * 2.0 - 1.0; vec3 n = vec3(p, 1.0 - abs(p.x) - abs(p.y)); if (n.z < 0.0) { n.xy = (1.0 - abs(n.yx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0); } return normalize(n); }
void vertex() { lo = VERTEX; fo = VERTEX.z; le = COLOR.r; NORMAL = normalize(NORMAL + (deo(CUSTOM1.w) - NORMAL) * boca.x + (deo(CUSTOM2.w) - NORMAL) * boca.y + (deo(CUSTOM3.w) - NORMAL) * boca.z); VERTEX += CUSTOM1.xyz * boca.x + CUSTOM2.xyz * boca.y + CUSTOM3.xyz * boca.z; { VERTEX = gira_cab(VERTEX, 1.0); NORMAL = gira_n(NORMAL, 1.0); } }
float az3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float ru3(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(az3(i), az3(i + vec3(1, 0, 0)), f.x), mix(az3(i + vec3(0, 1, 0)), az3(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(az3(i + vec3(0, 0, 1)), az3(i + vec3(1, 0, 1)), f.x), mix(az3(i + vec3(0, 1, 1)), az3(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void fragment() {
	float n = ru3(lo * 40.0); vec3 enc = mix(vec3(0.40, 0.145, 0.135), vec3(0.46, 0.19, 0.17), n); vec3 len = mix(vec3(0.36, 0.13, 0.125), vec3(0.45, 0.20, 0.185), ru3(lo * 90.0));
	vec3 di = mix(vec3(0.58, 0.50, 0.385), vec3(0.64, 0.57, 0.46), ru3(lo * vec3(30.0, 6.0, 30.0)));
	float d = max(frente - fo, 0.0); float os = mix(0.03, 1.0, exp(-d * d * 22.0)); ALBEDO = mix(mix(enc, len, le), di, diente) * os * mix(0.62, 0.8, diente); ROUGHNESS = mix(0.42, 0.24, diente); SPECULAR = mix(0.16, 0.42, diente) * os * os; SSS_STRENGTH = 0.12 * os; AO = os; AO_LIGHT_AFFECT = 0.5;
}
