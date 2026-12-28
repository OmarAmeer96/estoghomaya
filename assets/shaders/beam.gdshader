shader_type spatial;
// A flat shaft of sunlight behind the shutter: bright bands where the slats let light through, fading into the shop.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
instance uniform float strength = 1.0;
uniform vec3 color : source_color = vec3(1.0, 0.76, 0.48);
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float along = UV.y;
	float side = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	float bands = 0.7 + 0.3 * sin(UV.x * 40.0 + sin(UV.x * 13.0) * 2.0);
	float fade = smoothstep(0.0, 0.05, along) * pow(1.0 - along, 1.4);
	vec3 n = normalize(cross(dFdx(world), dFdy(world)));
	float flat_ = smoothstep(0.02, 0.35, abs(dot(n, normalize(CAMERA_POSITION_WORLD - world))));     // never a line seen from its edge
	float near = smoothstep(0.5, 6.0, distance(CAMERA_POSITION_WORLD, world));
	ALBEDO = color;
	ALPHA = side * bands * fade * flat_ * near * strength * 0.045;
}
