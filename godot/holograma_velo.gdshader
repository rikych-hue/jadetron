shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// oscurece un poco lo que queda detras de la terminal, para que la letra se lea y el se siga viendo
uniform float paso = 60.0; uniform float cierra = 0.0; uniform float video = 0.0; uniform float oye = 0.0;
// el laser recorre 22 franjas (sube y baja); cada celda hexagonal nace cuando el la toca, se abre y se enfria. x: hace cuanto la toco, y: distancia a su orilla viva, z: si ya hay vidrio
float franja(vec2 u) { float x = clamp(u.x, 0.0, 0.9999) * 22.0; float i = floor(x); return i + (mod(i, 2.0) > 0.5 ? 1.0 - clamp(u.y, 0.0, 1.0) : clamp(u.y, 0.0, 1.0)); }
vec3 celda(vec2 u, float ps, float ci) { vec2 p = u * vec2(1.78, 1.0) * 21.0; vec2 r = vec2(1.0, 1.732); vec2 a = mod(p, r) - r * 0.5; vec2 b = mod(p - r * 0.5, r) - r * 0.5; vec2 g = dot(a, a) < dot(b, b) ? a : b; vec2 ce = p - g; g = abs(g); float bo = 0.5 - max(g.x, dot(g, vec2(0.5, 0.866)));
	float d = ps - franja(ce / 21.0 / vec2(1.78, 1.0)) - fract(sin(dot(floor(ce * 2.0 + 0.5), vec2(12.99, 78.23))) * 43758.5) * 1.1; float t = smoothstep(0.0, 1.0, d * 0.55); if (ci > 0.5) { t = 1.0 - t; } float o = bo - 0.5 * (1.0 - t); return vec3(d, o, o > 0.0 && t > 0.0 ? 1.0 : 0.0); }
void fragment() { if (celda(UV, paso, cierra).z < 0.5) { discard; } vec2 b = min(UV, 1.0 - UV); ALBEDO = mix(vec3(0.012, 0.007, 0.002), vec3(0.001, 0.010, 0.004), oye); ALPHA = (video > 0.5 ? 0.82 : 0.67) * smoothstep(0.0, 0.012, min(b.x, b.y)); }
