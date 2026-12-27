shader_type canvas_item;
// One picture of Color by Number: which piece is where, the paint of each piece, and the lines on top.
uniform sampler2D pieces : filter_nearest;
uniform sampler2D paints : filter_nearest;
uniform sampler2D scribble : filter_linear, hint_default_transparent;   // what the crayon has drawn so far
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 splash[8];          // piece, where the finger was, how far the paint has run
uniform vec4 glow : source_color = vec4(0.0);
uniform float alive = 0.0;       // a finished picture moves
uniform float when = 0.0;

void fragment() {
	vec2 uv = UV + alive * vec2(sin(UV.y * 7.0 + when * 2.6) * 0.007, sin(UV.x * 6.0 + when * 2.1) * 0.008);
	uv = clamp(uv, vec2(0.0), vec2(1.0));
	int id = int(texture(pieces, uv).r * 255.0 + 0.5);
	vec4 paint = texelFetch(paints, ivec2(id, 0), 0);
	float lit = texelFetch(paints, ivec2(id, 1), 0).r;
	float g = texture(grain, uv * vec2(4.0, 3.0)).r;
	vec3 blank = vec3(0.975, 0.955, 0.905);
	if (lit > 0.5) {
		float stripe = step(0.5, fract((uv.x * 1.333 + uv.y) * 26.0));
		blank = mix(blank, glow.rgb, glow.a * (0.30 + 0.35 * stripe));
	}
	bool wet = paint.a > 0.5;
	for (int i = 0; i < 8; i++) {
		if (int(splash[i].x + 0.5) == id && splash[i].w > 0.0) {
			vec2 d = (uv - splash[i].yz) * vec2(1.333, 1.0);
			float edge = 0.012 * sin(atan(d.y, d.x) * 9.0);
			if (length(d) + edge > splash[i].w) { wet = false; }
		}
	}
	vec4 wax = texture(scribble, uv);
	// Wax skips over the grain of the paper
	float rub = wax.a * smoothstep(0.02, 0.30, g - 0.28 + wax.a * 0.32);
	vec3 under = mix(blank * mix(0.95, 1.03, g), wax.rgb / max(wax.a, 0.001) * mix(0.86, 1.10, g), clamp(rub, 0.0, 1.0));
	vec3 c = wet ? paint.rgb * mix(0.84, 1.12, g) : under;
	vec4 ink = texture(TEXTURE, uv);
	COLOR = vec4(mix(c, ink.rgb, ink.a), 1.0);
}
