shader_type canvas_item;
// Acabado de foto: grano fino solo donde hay luz (el fondo sigue negro) y orillas del sensor
uniform sampler2D pantalla : hint_screen_texture, filter_linear; uniform float grano = 0.020;
float az(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec3 c = texture(pantalla, SCREEN_UV).rgb; vec2 px = floor(FRAGCOORD.xy); float t = floor(mod(TIME * 24.0, 97.0));
	float l = dot(c, vec3(0.3, 0.6, 0.1)); vec3 g = vec3(az(px + t * 3.1), az(px + t * 5.7 + 40.0), az(px + t * 7.3 + 80.0)) - 0.5; g = mix(vec3(g.x), g, 0.35);
	c += g * grano * 2.0 * smoothstep(0.01, 0.20, l) * (1.0 - 0.6 * l); COLOR = vec4(c, 1.0);
}
