shader_type spatial;
// Cut-paper look: soft light steps and a fine paper grain.
render_mode cull_back;
uniform vec4 paper_color : source_color = vec4(1.0);
uniform float grain : hint_range(0.0, 0.3) = 0.07;
varying vec3 obj;
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void vertex() { obj = VERTEX; }
void fragment() {
	float g = hash(floor(obj * 0.6)) - 0.5;
	ALBEDO = clamp(paper_color.rgb * (1.0 + g * grain), 0.0, 1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float s = 0.30 * smoothstep(0.0, 0.06, d) + 0.38 * smoothstep(0.28, 0.34, d) + 0.32 * smoothstep(0.62, 0.70, d);
	DIFFUSE_LIGHT += s * LIGHT_COLOR / PI;
}
