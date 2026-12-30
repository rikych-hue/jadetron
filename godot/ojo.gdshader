shader_type spatial;
#include "res://cabeza.gdshaderinc"
uniform float vis = 0.0; const float arte = 1.0; uniform float merc = 0.0; uniform float muda = 1.0; uniform float energia = 0.0; uniform sampler2D iris_t : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 c0; uniform vec3 e0; uniform vec3 c1; uniform vec3 e1; uniform mat3 g0; uniform mat3 g1; uniform float iris = 0.357; uniform float pupila = 0.135;
varying vec3 loc;
varying vec3 cab;
void vertex() { loc = VERTEX; bool izq = VERTEX.x > 0.0; VERTEX = izq ? c0 + g0 * (VERTEX - c0) : c1 + g1 * (VERTEX - c1); NORMAL = izq ? g0 * NORMAL : g1 * NORMAL; cab = VERTEX; VERTEX = gira_cab(VERTEX, 1.0); NORMAL = gira_n(NORMAL, 1.0); }
float az(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ru(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(az(i), az(i + vec2(1, 0)), f.x), mix(az(i + vec2(0, 1)), az(i + vec2(1, 1)), f.x), f.y); }
float az3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float ru3(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(az3(i), az3(i + vec3(1, 0, 0)), f.x), mix(az3(i + vec3(0, 1, 0)), az3(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(az3(i + vec3(0, 0, 1)), az3(i + vec3(1, 0, 1)), f.x), mix(az3(i + vec3(0, 1, 1)), az3(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
float vena(vec2 cs, float a, float k, float gr, float se) {      // hilos que serpentean desde las orillas hacia el iris
	float w = (ru3(vec3(cs * 4.0, a * 6.0 + se)) - 0.5) * 0.7 + (ru3(vec3(cs * 13.0, a * 20.0 + se)) - 0.5) * 0.28; float n = ru3(vec3(cs * k + w, a * 0.5 + se)); float gg = gr * mix(0.35, 1.0, smoothstep(0.45, 1.1, a)); return (1.0 - smoothstep(gg * 0.1, gg, abs(n - 0.5))) * smoothstep(0.38, 0.62, ru3(vec3(cs * k * 0.9 + 7.0, a * 2.0 + se))); }
void fragment() {
	bool izq = loc.x > 0.0; vec3 c = izq ? c0 : c1; vec3 e = izq ? e0 : e1; vec3 d = normalize(loc - c);
	float a = acos(clamp(dot(d, e), -1.0, 1.0)); vec3 u = normalize(cross(vec3(0, 1, 0), e)); float g = atan(dot(d, cross(e, u)), dot(d, u));
	float r = a / iris; float fib = ru(vec2(g * 26.0, r * 3.0)) * 0.6 + ru(vec2(g * 60.0, r * 5.0 + 9.0)) * 0.4;
	vec3 ir = mix(vec3(0.050, 0.066, 0.058), vec3(0.190, 0.230, 0.205), fib) * mix(0.75, 1.15, smoothstep(0.4, 0.8, r));      // verde grisaceo
	ir = mix(ir, vec3(0.16, 0.105, 0.040), (1.0 - smoothstep(0.42, 0.66, r + fib * 0.12)) * 0.55);
	ir *= mix(1.0, 0.12, smoothstep(0.78, 1.0, r)); ir = mix(vec3(0.002), ir, smoothstep(pupila - 0.012, pupila + 0.012, a));
	vec2 iu = vec2(dot(d, u), -dot(d, cross(e, u))) / sin(iris); ir = texture(iris_t, iu / 1.12 * 0.5 + 0.5).rgb ; ir = mix(vec3(dot(ir, vec3(0.30, 0.55, 0.15))), ir, 0.50) * vec3(0.86, 0.88, 0.74);      // iris generado
	ir *= mix(1.0, 0.45, smoothstep(0.86, 1.02, r)); ir = mix(vec3(0.0015), ir, smoothstep(0.27, 0.32, r));
	if (vis > 0.5) { float an = 0.5 + 0.5 * cos(g * 24.0); float ai = smoothstep(0.05, 0.0, abs(r - 0.62)) + smoothstep(0.04, 0.0, abs(r - 0.86)); ir = mix(vec3(0.030, 0.070, 0.115), vec3(0.125, 0.235, 0.330), fib * 0.6 + an * 0.25) * mix(1.0, 0.14, smoothstep(0.80, 1.0, r)); ir = mix(ir, vec3(0.27, 0.42, 0.52), ai * 0.45); ir = mix(vec3(0.0015), ir, smoothstep(0.27, 0.32, r)); }      // iris mecanico azul
	if (arte > 0.5) { float l = dot(ir, vec3(0.30, 0.55, 0.15)); ir = vec3(0.10, 1.00, 0.28) * l * 1.6; }      // skin de Mexico: ojos verde jade
	float v = smoothstep(0.62, 0.70, ru(vec2(g * 14.0 + ru(vec2(a * 14.0, g * 5.0)) * 2.0, a * 5.0))) * smoothstep(0.5, 1.1, a) ;
	vec2 cs = vec2(cos(g), sin(g)); float lej = smoothstep(0.44, 0.85, a); float se = izq ? 3.0 : 19.0; float ve = max(vena(cs, a, 9.0, 0.050, se), 0.6 * vena(cs, a, 19.0, 0.080, se + 5.0)) * lej;
	vec3 es = mix(vec3(0.43, 0.365, 0.335), vec3(0.42, 0.17, 0.135), clamp(smoothstep(0.55, 1.25, a) * 0.45 + v * 0.12, 0.0, 1.0)); es = mix(es, vec3(0.34, 0.060, 0.045), ve * 0.46);      // venitas
	vec3 h = normalize(cab - c); float som = smoothstep(0.42, 0.08, h.y) * smoothstep(-0.75, -0.25, h.y);      // sombra del parpado y las pestanas
	som *= mix(0.45, 1.0, smoothstep(0.62, 0.25, abs(h.x)));
	ALBEDO = mix(ir, es, smoothstep(0.92, 1.08, r)) * mix(0.16, 1.0, som); EMISSION = ir * (1.0 - smoothstep(0.9, 1.0, r)) * (0.10 + vis * 0.22 * energia) * som;
	ROUGHNESS = 0.6; SPECULAR = 0.1; AO = som; AO_LIGHT_AFFECT = 0.3;
	float me = (muda >= 1.0 || (merc > 0.5 ? mix(-1.2, 4.6, muda) - loc.y : loc.y - mix(4.6, -3.2, muda)) > 0.5) ? merc : 1.0 - merc;      // cambian cuando la ola de escamas llega a ellos
	if (me > 0.5) { float bl = smoothstep(0.92, 1.08, r); ALBEDO = mix(ALBEDO, vec3(0.62, 0.65, 0.70) * mix(0.35, 1.0, som), bl); METALLIC = bl; ROUGHNESS = mix(0.3, 0.12, bl); EMISSION *= 1.8; }      // ojos de plata con el iris encendido
}
