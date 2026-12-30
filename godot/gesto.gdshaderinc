// x cejas arriba, y ceno, z sonrisa; ladeo: una ceja mas que la otra
uniform vec3 gesto = vec3(0.0); uniform float ladeo = 0.0; uniform sampler2D boca_t : filter_linear, repeat_disable;
vec3 capa(vec2 u, float k) { return textureLod(boca_t, vec2(u.x, (clamp(u.y, 0.001, 0.999) + k) / 9.0), 0.0).rgb; }
vec3 pes(float x) { return vec3(max(gesto.x + ladeo * clamp(x * 4.0, -1.0, 1.0), 0.0), gesto.y, gesto.z); }
bool hay_gesto() { return abs(gesto.x) + abs(gesto.y) + abs(gesto.z) + abs(ladeo) > 0.0005; }
vec3 expresa(vec2 u, float x) { if (!hay_gesto()) { return vec3(0.0); } vec3 g = pes(x); return capa(u, 3.0) * g.x + capa(u, 4.0) * g.y + capa(u, 5.0) * g.z; }
vec3 expresa_n(vec2 u, float x) { if (!hay_gesto()) { return vec3(0.0); } vec3 g = pes(x); return capa(u, 6.0) * g.x + capa(u, 7.0) * g.y + capa(u, 8.0) * g.z; }
