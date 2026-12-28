shader_type canvas_item;
// The aiming marks, worked out for every pixel of the real screen, so they are sharp at any density.
uniform vec4 light : source_color;
uniform vec4 dark : source_color;
uniform float ring;            // radius of a full ring, 0 = none (the crosshair)
uniform float from_;           // the four lines: where they start and end
uniform float to_;
uniform float thick;           // half of a line's width
uniform float dot_;            // radius of the middle dot, 0 = none
uniform float edge;            // width of the dark edge
uniform float reload;          // 1 = just fired, 0 = ready
uniform float reload_ring;     // radius of the ring that fills while reloading, 0 = none
uniform float px = 1.0;         // size of a screen pixel in our units
varying vec2 at;

void vertex() {
	at = VERTEX;
}

float line_to(vec2 p, float half_width) {      // the four lines, as one, with round ends
	p = abs(p);
	p = p.x > p.y ? p : p.yx;
	float x = clamp(p.x, from_ + half_width, to_ - half_width);
	return length(p - vec2(x, 0.0)) - half_width;
}

void fragment() {
	float h = max(round(thick / px), 1.0) * px;              // whole pixels: straight edges stay clean
	float d = line_to(at, h);
	float r = length(at);
	if (ring > 0.0) d = min(d, abs(r - ring) - h);
	if (dot_ > 0.0) d = min(d, r - max(dot_, h));
	if (reload_ring > 0.0 && reload > 0.0) {
		float turn = fract(atan(at.x, -at.y) / TAU + 1.0);
		float past = (turn - (1.0 - reload)) * TAU * r;       // beyond the filled part
		d = min(d, max(abs(r - reload_ring) - h, past));
	}
	float inside = clamp(0.5 - d / px, 0.0, 1.0);
	float e = max(round(edge / px), edge > 0.0 ? 1.0 : 0.0) * px;
	float around = edge > 0.0 ? clamp(0.5 - (d - e) / px, 0.0, 1.0) * dark.a : 0.0;
	float a = mix(around, 1.0, inside * light.a);
	COLOR = vec4(mix(dark.rgb, light.rgb, a > 0.0 ? inside * light.a / a : 1.0), edge > 0.0 ? a : inside * light.a);
}
