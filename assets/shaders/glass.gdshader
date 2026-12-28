shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
// Thin old glass: nearly nothing seen straight on, a bright edge, and the marks of fingers.
uniform sampler2D grunge : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.80, 0.90, 0.86);
uniform float body = 0.07;
void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	vec3 g = texture(grunge, UV * 1.7).rgb;
	float mark = smoothstep(0.16, 0.5, g.b) * 0.10 + smoothstep(0.35, 0.7, g.r) * 0.05;
	ALBEDO = tint * mix(0.35, 0.9, mark * 4.0);
	ALPHA = clamp(body + f * 0.55 + mark, 0.0, 0.9);
	ROUGHNESS = 0.04 + mark * 2.0;
	SPECULAR = 0.7;
	METALLIC = 0.0;
}
