shader_type spatial;
// Island terrain: per-island vertex-colour palette for grass/highland, blended with REAL photographed
// PBR rock (steep slopes) and sand (shoreline) textures so cliffs and beaches read as actual material, not flat colour.
uniform sampler2D detail_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_depth : filter_linear_mipmap, repeat_enable;            // crevice/height map, used for AO-style darkening (not a true normal map)
uniform sampler2D rock_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_metal : filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_rough : filter_linear_mipmap, repeat_enable;
uniform float rock_slope = 0.62;
uniform float tex_scale = 0.045;
varying vec3 wpos;
varying vec3 wnormal;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec2 uv = wpos.xz * tex_scale;
	float n1 = texture(detail_noise, wpos.xz * 0.08).r;
	float n2 = texture(detail_noise, wpos.xz * 0.08 * 6.3).r;
	float slope = 1.0 - clamp(wnormal.y, 0.0, 1.0);
	float rockmix = smoothstep(rock_slope * 0.5, rock_slope, slope + (n1 - 0.5) * 0.25);
	float beachmix = (1.0 - smoothstep(-1.0, 2.5, wpos.y)) * (1.0 - rockmix); // low & flat = sand shoreline
	vec3 tri = pow(abs(wnormal), vec3(4.0));
	tri /= max(tri.x + tri.y + tri.z, 0.0001);

	vec3 base = COLOR.rgb * (0.75 + 0.5 * n1) * (0.9 + 0.2 * n2);             // per-island painted palette
	vec3 rock_x = texture(rock_albedo, wpos.zy * tex_scale).rgb;
	vec3 rock_y = texture(rock_albedo, wpos.xz * tex_scale).rgb;
	vec3 rock_z = texture(rock_albedo, wpos.xy * tex_scale).rgb;
	vec3 rockcol = (rock_x * tri.x + rock_y * tri.y + rock_z * tri.z) * (0.7 + 0.5 * texture(rock_depth, uv).r);
	vec3 sandcol = texture(sand_albedo, uv * 1.6).rgb;

	ALBEDO = mix(mix(base, rockcol, rockmix), sandcol, beachmix);
	float ao = mix(1.0, texture(rock_ao, uv).r, rockmix);
	float rough = mix(mix(0.95, texture(rock_rough, uv).r, rockmix), texture(sand_rough, uv * 1.6).r, beachmix);
	ROUGHNESS = rough; AO = ao; AO_LIGHT_AFFECT = 0.6; SPECULAR = 0.2;
	METALLIC = texture(rock_metal, uv).r * rockmix * 0.15;                    // trace mineral glint on exposed rock only
	vec3 detail_normal = normalize(wnormal + vec3(dFdx(n1), 0.0, dFdy(n1)) * 0.65);
	NORMAL = normalize((VIEW_MATRIX * vec4(detail_normal, 0.0)).xyz);
}
