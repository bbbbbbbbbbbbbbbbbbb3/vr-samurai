shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform vec4 deep_color : source_color = vec4(0.02, 0.18, 0.28, 0.9);
uniform vec4 shallow_color : source_color = vec4(0.1, 0.5, 0.55, 0.8);
uniform float wave_speed = 0.45;
uniform float wave_height = 0.22;
varying vec3 wpos;
float wave(vec2 p, float t) {
	return sin(dot(p, vec2(0.72, 0.31)) * 0.055 + t) * 0.46
		+ sin(dot(p, vec2(-0.22, 0.91)) * 0.083 - t * 1.23) * 0.34
		+ sin(dot(p, vec2(0.81, -0.58)) * 0.15 + t * 0.72) * 0.20;
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave(wpos.xz, TIME * wave_speed) * wave_height;
}
void fragment() {
	float e = 0.8;
	float h = wave(wpos.xz, TIME * wave_speed);
	vec3 n = normalize(vec3(h - wave(wpos.xz + vec2(e, 0.0), TIME * wave_speed), 2.6, h - wave(wpos.xz + vec2(0.0, e), TIME * wave_speed)));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 4.0);
	float foam = smoothstep(0.72, 0.94, h + 0.5);
	vec3 water = mix(deep_color.rgb, shallow_color.rgb, clamp(0.18 + fres * 0.72 + h * 0.12, 0.0, 1.0));
	water = mix(water, vec3(0.78, 0.9, 0.86), foam * 0.45);
	ALBEDO = water;
	ROUGHNESS = mix(0.24, 0.08, fres);
	METALLIC = 0.04;
	SPECULAR = 0.72;
	EMISSION = water * 0.025;
}
