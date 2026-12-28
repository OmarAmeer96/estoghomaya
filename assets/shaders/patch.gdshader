shader_type spatial;
// A soft dark patch where an object stands, when real shadows are off. It takes light away, so it never glows in a dark corner.
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, cull_disabled;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = pow(pow(abs(p.x), 3.0) + pow(abs(p.y), 3.0), 1.0 / 3.0);
	ALBEDO = vec3(1.0 - 0.60 * (1.0 - smoothstep(0.35, 1.0, r)));
}
