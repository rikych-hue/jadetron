shader_type spatial;
render_mode cull_disabled;
#include "res://cabeza.gdshaderinc"
#include "res://marca_roja.gdshaderinc"
#include "res://personaje.gdshaderinc"
// tela dorada pesada, un poco traslucida; abajo se mueve con el aire
varying vec3 loc; varying vec3 nl;
void vertex() { loc = VERTEX; nl = NORMAL;float s = smoothstep(0.30, 0.95, UV.y); float o = sin(UV.x * 17.0 + TIME * 1.1 - UV.y * 5.0) * 0.6 + sin(UV.x * 31.0 - TIME * 1.7 + UV.y * 3.0) * 0.4; VERTEX += normalize(NORMAL * vec3(1.0, 0.2, 1.0) + vec3(0.0001)) * o * 0.075 * s; VERTEX += NORMAL * v_alza(loc); VERTEX = respira(VERTEX); }
void fragment() {
	if (v_fuera(loc, FRAGCOORD.xy)) { discard; }
	vec2 g = vec2(UV.x * 1500.0, UV.y * 700.0); float ce = 1.0 - smoothstep(0.25, 0.6, length(fwidth(g))); float te = mix(0.5, (0.5 + 0.5 * sin(g.x * TAU * 0.5)) * 0.5 + (0.5 + 0.5 * sin(g.y * TAU * 0.5)) * 0.5, ce); float va = mr(loc * 5.0) * 0.6 + mr(loc * 17.0) * 0.4;
	float bo = max(smoothstep(0.016, 0.012, min(UV.x, 1.0 - UV.x)), smoothstep(0.022, 0.016, UV.y)); vec3 n = NORMAL;      // pliegues que nacen en el cuello y se abren
	float fu = UV.x * 1.0 + 0.012 * sin(UV.y * 9.0 + UV.x * 14.0); float ab = smoothstep(0.17, 0.36, UV.y); float H = (pow(0.5 + 0.5 * sin(fu * 74.0), 1.6) * 0.030 + sin(fu * 137.0 + 1.0) * 0.009) * ab * (0.55 + 0.45 * mr(vec3(UV.x * 16.0, UV.y * 1.5, 2.0))); float ho = (0.5 + 0.5 * sin(fu * 74.0)) * ab;
	vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec3 r1 = cross(dy, n); vec3 r2 = cross(n, dx); float det = dot(dx, r1); NORMAL = normalize(abs(det) * n - sign(det) * (dFdx(H) * r1 + dFdy(H) * r2));
	ALBEDO = mix(vec3(0.170, 0.092, 0.014), vec3(0.245, 0.142, 0.027), va) * (0.80 + 0.30 * te) * mix(1.0, mix(0.50, 1.10, ho), ab); ALBEDO = mix(ALBEDO, vec3(0.46, 0.33, 0.11), bo); ROUGHNESS = mix(0.62, 0.34, bo); METALLIC = mix(0.10, 0.6, bo); SPECULAR = 0.4; BACKLIGHT = vec3(0.16, 0.08, 0.012) * (1.0 - bo); RIM = 0.18; RIM_TINT = 0.8;
	EMISSION = vec3(1.0, 0.55, 0.10) * bo * v_corre(loc) * 0.5 + vec3(0.25, 0.75, 0.60) * fase * 0.05;
	if (arte > 0.5) { vec3 a1 = vec3(0.300, 0.004, 0.010);ALBEDO = mix(a1 * (0.80 + 0.40 * va) * (0.80 + 0.30 * te) * mix(1.0, mix(0.50, 1.10, ho), ab), vec3(0.46, 0.33, 0.11), bo); BACKLIGHT = a1 * 0.5 * (1.0 - bo); vec4 ca = v_calendario(loc, normalize(nl)); float ke = ca.y * (1.0 - bo); ALBEDO = mix(ALBEDO, v_solcol(ca) * 0.50, ke * ca.x); EMISSION += v_poder(ca, loc) * ke;
		float gx = min(UV.x, 1.0 - UV.x); float gh = 0.020 + 0.011 * (3.0 - floor(abs(fract(UV.y * 20.0) - 0.5) * 6.0)); float gre = step(0.028, gx) * step(gx, 0.028 + gh);      // cenefa de piramides en las orillas de la capa
		ALBEDO = mix(ALBEDO, vec3(0.90, 0.56, 0.12), gre); METALLIC = mix(METALLIC, 0.9, gre); ROUGHNESS = mix(ROUGHNESS, 0.28, gre); EMISSION += vec3(1.0, 0.52, 0.08) * gre * (0.10 + 1.2 * v_corre(loc)); }
	vec4 mu = v_muda(loc);
	if (mu.x > 0.5) { ALBEDO = vec3(0.66, 0.68, 0.73) * mix(1.0, mix(0.55, 1.05, ho), ab) * (1.0 - 0.5 * bo); METALLIC = 1.0; ROUGHNESS = 0.16; BACKLIGHT = vec3(0.0); RIM = 0.0;
		float hm = v_ola(loc) * 0.030; vec3 m1 = cross(dy, NORMAL); vec3 m2 = cross(NORMAL, dx); float md = dot(dx, m1); NORMAL = normalize(abs(md) * NORMAL - sign(md) * (dFdx(hm) * m1 + dFdy(hm) * m2));
		EMISSION += vec3(1.0, 0.50, 0.06) * v_anillo(loc) * 0.20; }
	EMISSION = v_verde(EMISSION, loc); V_ESCAMAS(mu) }
