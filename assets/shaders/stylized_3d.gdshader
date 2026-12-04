shader_type spatial;
render_mode diffuse_lambert;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_texture = false;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform vec3 shadow_tint : source_color = vec3(0.46, 0.52, 0.66);
uniform vec3 sun_tint : source_color = vec3(1.04, 1.00, 0.94);
uniform float wrap_amount = 0.28;
uniform float rim_strength = 0.14;
uniform vec3 rim_color : source_color = vec3(1.0, 0.96, 0.86);
uniform float spec_strength = 0.0;
uniform float hit_flash = 0.0;
uniform vec3 hit_flash_color : source_color = vec3(1.0, 0.96, 0.86);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;

void fragment() {
	vec3 base = albedo_color.rgb;
	if (use_texture) {
		base *= texture(albedo_tex, UV * uv_scale).rgb;
	}
	ALBEDO = mix(base, hit_flash_color, hit_flash * 0.55);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	METALLIC = 0.0;
	EMISSION = hit_flash_color * hit_flash * 1.4;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-wrap_amount, 0.58, ndotl) * ATTENUATION;
	DIFFUSE_LIGHT += mix(shadow_tint, sun_tint, lit);
	vec3 half_v = normalize(LIGHT + VIEW);
	float spec = pow(max(dot(NORMAL, half_v), 0.0), 22.0) * lit * spec_strength;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * lit * rim_strength;
	SPECULAR_LIGHT += emission_color * emission_energy + rim_color * (rim + spec);
}
