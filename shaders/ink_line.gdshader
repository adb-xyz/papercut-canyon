shader_type spatial;
// Ink outline. The smooth direction is packed in UV2 so that sharp card edges get an unbroken line.
render_mode unshaded, cull_front, shadows_disabled;
uniform vec4 ink : source_color = vec4(0.17, 0.114, 0.078, 1.0);
uniform float width : hint_range(0.0, 4.0) = 1.1;
vec3 unpack(vec2 e) {
	e = e * 2.0 - 1.0;
	vec3 v = vec3(e, 1.0 - abs(e.x) - abs(e.y));
	if (v.z < 0.0) { v.xy = (1.0 - abs(v.yx)) * vec2(v.x >= 0.0 ? 1.0 : -1.0, v.y >= 0.0 ? 1.0 : -1.0); }
	return normalize(v);
}
void vertex() {
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float s = length(MODEL_MATRIX[0].xyz);
	VERTEX += unpack(UV2) * (-p.z * 0.001 * width / s);
}
void fragment() { ALBEDO = ink.rgb; }
