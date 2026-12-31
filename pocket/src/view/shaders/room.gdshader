shader_type canvas_item;
// The arcade around the table: purple paper with rays of light, and the checkered floor.

uniform vec2 size = vec2(1600.0, 900.0);
uniform vec2 lamp = vec2(970.0, 360.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = UV * size;
	vec3 col = vec3(0.275, 0.227, 0.4);
	vec2 d = px - vec2(size.x * 0.5, size.y * 0.92);
	float a = atan(d.x, -d.y);
	float ray = smoothstep(0.075, 0.068, abs(mod(a + 0.17, 0.34) - 0.17)) * step(abs(a), 1.5);
	col += vec3(0.045, 0.04, 0.03) * ray;
	float floor_y = size.y - 130.0;
	if (px.y > floor_y) {
		vec2 c = floor(vec2(px.x / 80.0, (px.y - floor_y) / 50.0));
		col = mod(c.x + c.y, 2.0) < 1.0 ? vec3(0.184, 0.157, 0.29) : vec3(0.353, 0.29, 0.502);
	}
	// The grain of paper
	col *= 0.95 + 0.07 * noise(px * vec2(0.9, 0.35)) + 0.05 * noise(px * 0.06);
	COLOR = vec4(col, 1.0);
}
