shader_type spatial;
// Building and furniture: a scanned surface that repeats at its real size, plus what years of use add.
// COLOR.r: how close to an edge (1) - there the paint is rubbed off. COLOR.g: dirt. COLOR.b: each piece has its own tone.
uniform sampler2D diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grunge : filter_linear_mipmap_anisotropic, repeat_enable;   // r dust, g stains, b fingerprints
uniform vec3 tint : source_color = vec3(1.0);
uniform float saturation = 1.0;
uniform float normal_depth = 1.0;
uniform float wear = 0.5;
uniform vec3 wear_color : source_color = vec3(0.52, 0.38, 0.24);
uniform float wear_metal = 0.0;
uniform float wear_rough = 0.7;
uniform float dust = 0.35;
uniform vec3 dust_color : source_color = vec3(0.60, 0.52, 0.42);
uniform float grime = 0.4;
uniform float rough_mul = 1.0;
uniform float rough_add = 0.0;
uniform float tone = 0.25;
uniform bool turn = false;      // the picture's grain runs up and down, the wood's runs along
varying vec3 at;
varying vec3 up;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	vec2 uv = turn ? vec2(-UV.y, UV.x) * 1.2 : UV;
	vec3 c = texture(diff, uv).rgb;
	vec3 a = texture(arm, uv).rgb;
	vec3 n = abs(normalize(up));
	vec2 w = n.y > 0.6 ? at.xz : (n.x > n.z ? at.zy : at.xy);
	vec3 g = texture(grunge, w * 0.071).rgb;
	float fine = texture(grunge, w * 0.31 + 0.37).r;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, saturation) * tint * (1.0 + (COLOR.b - 0.5) * tone);
	float rub = smoothstep(0.50, 0.68, COLOR.r * COLOR.r * 0.62 + (g.r * 0.7 + fine * 0.6) * 0.62 - (1.0 - wear) * 0.42) * step(0.02, COLOR.r) * step(0.01, wear);
	c = mix(c, wear_color * (0.7 + 0.6 * fine), rub);
	float r = mix(a.g * rough_mul + rough_add, wear_rough, rub);
	float m = mix(a.b, wear_metal, rub);
	float dirt = clamp(smoothstep(0.25, 0.85, g.g * 0.7 + fine * 0.3) * grime + COLOR.g * (0.35 + g.g), 0.0, 1.0);
	c = mix(c, c * vec3(0.60, 0.54, 0.47), dirt);
	r = mix(r, 0.88, dirt * 0.6);
	float d = smoothstep(0.55, 0.95, normalize(up).y) * dust * smoothstep(0.10, 0.62, g.r + fine * 0.35);
	c = mix(c, dust_color, d);
	r = mix(r, 0.95, d);
	r = clamp(r + (g.b - 0.18) * 0.22, 0.05, 1.0);
	ALBEDO = c; ROUGHNESS = r; METALLIC = m * (1.0 - d) * (1.0 - dirt * 0.5);
	AO = a.r; AO_LIGHT_AFFECT = 0.3;
	vec3 bump = texture(nor, uv).rgb;
	NORMAL_MAP = turn ? vec3(bump.y, 1.0 - bump.x, bump.z) : bump; NORMAL_MAP_DEPTH = normal_depth * (1.0 - 0.5 * d);
}
