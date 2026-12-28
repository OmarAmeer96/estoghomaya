shader_type canvas_item;
// A page of the shopkeeper's credit notebook: scanned paper, pale blue squares, a red margin, a soft fold and worn edges.
uniform sampler2D paper : repeat_enable, filter_linear;
uniform vec4 line_color : source_color = vec4(0.663, 0.765, 0.855, 1.0);
uniform vec4 margin_color : source_color = vec4(0.753, 0.196, 0.169, 1.0);
uniform vec2 size = vec2(400.0, 600.0);
uniform float square = 24.0;
uniform float margin = 0.0;       // from the reading edge; 0: none
uniform float right_to_left = 1.0;
uniform float radius = 7.0;
varying vec2 at;
void vertex() { at = UV * size; }
float line(float x, float w) { float px = fwidth(x); return 1.0 - smoothstep(w * 0.5, w * 0.5 + px, abs(x)); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec3 c = texture(paper, at / 420.0).rgb;
	vec2 g = mod(at + square * 0.5, square) - square * 0.5;
	float ink = 0.55 + 0.45 * texture(paper, at / 90.0).r;
	c = mix(c, line_color.rgb, max(line(g.x, 1.1), line(g.y, 1.1)) * 0.62 * ink);
	if (margin > 0.0) {
		float x = right_to_left > 0.5 ? size.x - at.x : at.x;
		c = mix(c, margin_color.rgb, line(x - margin, 1.6) * 0.55 * ink);
	}
	vec2 e = min(at, size - at);
	float edge = min(e.x, e.y);
	c *= mix(0.90, 1.0, smoothstep(0.0, 16.0, edge));
	c = mix(c, c * vec3(0.97, 0.94, 0.88), smoothstep(size.y * 0.55, size.y, at.y));
	vec2 q = max(vec2(radius) - e, 0.0);
	float a = radius < 1.0 ? 1.0 : 1.0 - smoothstep(radius - 1.0, radius, length(q));
	COLOR = vec4(c, a * COLOR.a);
}
