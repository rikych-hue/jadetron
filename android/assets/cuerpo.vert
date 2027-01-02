#version 300 es
precision highp float;
layout(location = 0) in vec3 a_pos; layout(location = 1) in vec4 a_nor; layout(location = 2) in vec2 a_uv;
layout(location = 3) in vec4 a_d0; layout(location = 4) in vec4 a_d1; layout(location = 5) in vec4 a_d2; layout(location = 6) in vec4 a_d3;
layout(location = 7) in vec4 a_d4; layout(location = 8) in vec4 a_d5; layout(location = 9) in vec4 a_d6;
uniform mat4 vp; uniform int pieza; uniform float esc; uniform mat3 cabz; uniform float aire; uniform float parpado; uniform float tiempo;
uniform vec3 boca; uniform vec3 gesto; uniform float ladeo; uniform vec3 c0; uniform vec3 c1; uniform mat3 g0; uniform mat3 g1;
invariant gl_Position; out vec3 loc; out vec3 nl; out vec3 nw; out vec3 cab; out vec2 uv; out float den;
float peso_cab(vec3 p) { return smoothstep(0.85, 1.95, p.y + 0.75 * smoothstep(-0.35, 0.30, p.z)); }
vec3 gira_cab(vec3 p, float w) { vec3 q = p - vec3(-0.011, 1.38, -0.32); return p + (cabz * q - q) * w; }
vec3 respira(vec3 p) { float ab = 1.0 - smoothstep(-0.35, 0.95, p.y); float fr = smoothstep(-0.75, 0.25, p.z); float pe = exp(-pow((p.y + 0.9) / 0.95, 2.0)); return p + vec3(p.x * 0.030 * pe, 0.075 * ab, 0.150 * fr * pe) * aire; }
void main() {
	vec3 p = a_pos; loc = p; nl = a_nor.xyz; nw = nl; uv = a_uv; den = a_nor.w; cab = p; float w = 0.0;
	if (pieza == 5) { bool izq = p.x > 0.0; p = izq ? c0 + g0 * (p - c0) : c1 + g1 * (p - c1); nw = izq ? g0 * nw : g1 * nw; cab = p; w = 1.0; }
	else if (pieza == 1) { float hx = abs(p.x); float hk = smoothstep(0.75, 1.90, hx); p.x += sign(p.x) * hk * 0.16; p.y += hk * 0.07 * smoothstep(-1.2, 0.2, p.y); p.z += sign(p.z + 0.4) * hk * 0.03; p = respira(p); }
	else if (pieza == 2) { float s = smoothstep(0.30, 0.95, uv.y); float o = sin(uv.x * 17.0 + tiempo * 1.1 - uv.y * 5.0) * 0.6 + sin(uv.x * 31.0 - tiempo * 1.7 + uv.y * 3.0) * 0.4; p += normalize(nl * vec3(1.0, 0.2, 1.0) + vec3(0.0001)) * o * 0.075 * s; p = respira(p); }
	else {
		vec3 g = vec3(max(gesto.x + ladeo * clamp(p.x * 4.0, -1.0, 1.0), 0.0), gesto.yz);
		p += (a_d0.xyz * parpado + a_d1.xyz * boca.x + a_d2.xyz * boca.y + a_d3.xyz * boca.z + a_d4.xyz * g.x + a_d5.xyz * g.y + a_d6.xyz * g.z) * esc;
		if (pieza == 0) { w = peso_cab(loc); p = respira(p); } else { w = 1.0; } }
	if (w > 0.0) { p = gira_cab(p, w); nw = mix(nw, cabz * nw, w); }
	gl_Position = vp * vec4(p, 1.0);
}
