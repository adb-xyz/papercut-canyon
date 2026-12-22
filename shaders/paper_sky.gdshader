shader_type sky;
// Two sheets of sky paper fading into each other. The fade sits low because the shared camera looks down.
uniform vec4 top_color : source_color = vec4(0.66, 0.86, 0.89, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.96, 0.93, 0.82, 1.0);
uniform float low = -0.22;
uniform float high = 0.08;
void sky() { COLOR = mix(horizon_color.rgb, top_color.rgb, smoothstep(low, high, EYEDIR.y)); }
