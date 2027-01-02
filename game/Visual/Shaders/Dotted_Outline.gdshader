shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform float border_width = 0.025;
uniform float frequency = 8.0;
uniform float phase_speed = 1.0;
uniform vec2 size = vec2(1.0, 1.0);

void fragment() {
	vec2 edge = min(UV, vec2(1.0) - UV) * size;
	float distance_to_edge = min(edge.x, edge.y);
	float along_edge;
	if (edge.x < edge.y) {
		if (UV.x > 0.5) {
			along_edge = size.x + size.y * UV.y;
		} else {
			along_edge = 2.0 * size.x + size.y + size.y * (1.0 - UV.y);
		}
	} else {
		if (UV.y > 0.5) {
			along_edge = size.x + size.y + size.x * (1.0 - UV.x);
		} else {
			along_edge = size.x * UV.x;
		}
	}
	float dash = step(0.5, fract(along_edge * frequency - TIME * phase_speed));
	ALBEDO = color.rgb;
	ALPHA = (1.0 - step(border_width, distance_to_edge)) * dash * color.a;
}
