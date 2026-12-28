shader_type spatial;
// Old plaster: painted turquoise up to a line, whitewash above it, with stains running down and dirt along the floor.
uniform sampler2D diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D diff2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor2 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grunge : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0, 0.93, 0.78);
uniform vec3 tint2 : source_color = vec3(1.0);
uniform float line = 11.0;
uniform float scale2 = 0.5;
uniform float stains = 0.6;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 w = UV * 10.0;
	vec3 g = texture(grunge, w * 0.043).rgb;
	float fine = texture(grunge, w * 0.21 + 0.4).r;
	float low = smoothstep(line + 0.05 + (fine - 0.4) * 0.5, line - 0.05 + (fine - 0.4) * 0.5, at.y);
	float stripe = smoothstep(0.42, 0.36, abs(at.y - line - 0.1 + (fine - 0.4) * 0.25));
	vec3 c = mix(texture(diff, UV).rgb * tint, texture(diff2, UV * scale2).rgb * tint2, low);
	c = mix(c, c * vec3(0.40, 0.25, 0.20), stripe * 0.8);
	float run = texture(grunge, vec2(w.x * 0.09, w.y * 0.012)).g;                  // what ran down the wall
	float damp = smoothstep(0.34, 0.62, run) * smoothstep(8.0, 26.0, at.y + g.g * 8.0) + smoothstep(3.5, 0.0, at.y - g.g * 5.0) * 0.9;
	c = mix(c, c * vec3(0.52, 0.42, 0.32), clamp(damp * stains, 0.0, 0.85));
	c *= 0.86 + 0.3 * g.r;
	ALBEDO = c;
	ROUGHNESS = clamp(mix(0.86, 0.58, low) + (g.b - 0.2) * 0.25, 0.3, 1.0);
	NORMAL_MAP = mix(texture(nor, UV).rgb, texture(nor2, UV * scale2).rgb, low); NORMAL_MAP_DEPTH = 1.1;
}
