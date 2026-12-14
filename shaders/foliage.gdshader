shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D leaf_texture : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float sway = 0.12;
uniform float wind_speed = 1.2;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = clamp((VERTEX.y + 0.5) * 0.16, 0.0, 1.0);
	VERTEX.x += sin(TIME * wind_speed + w.x * 0.12 + w.z * 0.09) * sway * k;
	VERTEX.z += cos(TIME * wind_speed * 0.8 + w.z * 0.11) * sway * k * 0.7;
}
void fragment() {
	vec4 leaf = texture(leaf_texture, UV) * tint;
	ALBEDO = leaf.rgb;
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.85;
}
