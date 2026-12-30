shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// Water on the street. It is laid over the road only, and it mirrors what the camera can already see.
uniform sampler2D screen : hint_screen_texture, source_color, repeat_disable, filter_linear;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D noise : hint_default_black, repeat_enable, filter_linear_mipmap;
global uniform float fam_night;
global uniform sampler2D fam_lamps : hint_default_black, filter_linear, repeat_disable;
uniform vec3 sky : source_color = vec3(0.12, 0.15, 0.27);
uniform float amount = 0.0;
uniform float rain = 0.0;
uniform bool mirror = true;
uniform float plain = 0.5;       // how much of the empty sky shows in the water
varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	// Roads are the gray sheets that lie flat. Everything else folds away to nothing.
	float hi = max(COLOR.r, max(COLOR.g, COLOR.b));
	float lo = min(COLOR.r, min(COLOR.g, COLOR.b));
	float road = step(hi - lo, 0.16) * step(hi, 0.52) * step(0.9, n.y) * step(5.0, length(MODEL_MATRIX[0].xyz) * length(MODEL_MATRIX[2].xyz));
	POSITION = road > 0.5 ? PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
}

vec3 seen(vec2 uv, mat4 back) {
	float z = textureLod(depth, uv, 0.0).r;
	vec4 v = back * vec4(uv * 2.0 - 1.0, OUTPUT_IS_SRGB ? z * 2.0 - 1.0 : z, 1.0);
	return v.xyz / v.w;
}

void fragment() {
	float a = texture(noise, spot.xz * 0.043).r;
	float b = texture(noise, spot.zx * 0.17 + 0.3).r;
	float pool = smoothstep(0.50, 0.60, a * 0.8 + b * 0.2);
	float damp = mix(0.34, 1.0, pool);
	// Tiny waves. In the rain every drop makes a ring.
	vec2 wave = (vec2(b, texture(noise, spot.xz * 0.19 + 0.6).r) - 0.5) * mix(0.10, 0.018, pool);
	if (rain > 0.0) {
		vec2 cell = floor(spot.xz * 1.3);
		vec2 h = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5);
		vec2 q = fract(spot.xz * 1.3) - 0.5 - (h - 0.5) * 0.4;
		float t = fract(TIME * 0.9 + h.x);
		float ring = 1.0 - smoothstep(0.0, 0.05, abs(length(q) - t * 0.34));
		wave += normalize(q + 0.001) * ring * (1.0 - t) * 0.09 * rain;
	}
	vec3 up = normalize((VIEW_MATRIX * vec4(wave.x, 1.0, wave.y, 0.0)).xyz);
	bool flat_view = PROJECTION_MATRIX[3][3] > 0.5;
	vec3 look = flat_view ? vec3(0.0, 0.0, -1.0) : normalize(VERTEX);
	vec3 ray = reflect(look, up);
	vec3 found = sky;
	float caught = 0.0;
	if (mirror) {
		float hit = 0.0;
		vec3 got = vec3(0.0);
		float jitter = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5);
		for (int i = 0; i < 14; i++) {
			float far = 0.25 + (float(i) + jitter * 0.5) * (0.3 + 0.022 * float(i));
			vec4 c = PROJECTION_MATRIX * vec4(VERTEX + ray * far, 1.0);
			vec2 uv = c.xy / c.w * 0.5 + 0.5;
			if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) { break; }
			float gap = seen(uv, INV_PROJECTION_MATRIX).z - (VERTEX + ray * far).z;
			if (gap > 0.02 && gap < 1.3) {
				// Step back and close in on the edge, so the picture in the water is clean
				float near = max(0.0, far - 0.62);
				float past = far;
				for (int k = 0; k < 5; k++) {
					float mid = (near + past) * 0.5;
					vec4 m = PROJECTION_MATRIX * vec4(VERTEX + ray * mid, 1.0);
					vec2 u = m.xy / m.w * 0.5 + 0.5;
					if (seen(u, INV_PROJECTION_MATRIX).z > (VERTEX + ray * mid).z) { past = mid; uv = u; } else { near = mid; }
				}
				got = textureLod(screen, uv, 0.0).rgb;
				hit = 1.0 - smoothstep(4.5, 8.0, far);
				break;
			}
		}
		found = mix(sky, got, hit);
		caught = hit;
	}
	float skim = flat_view ? 0.62 : mix(0.35, 0.9, pow(1.0 - clamp(-dot(look, up), 0.0, 1.0), 2.0));
	// A street lamp stands in the water as a long warm smear below itself
	vec3 smear = vec3(0.0);
	if (flat_view && fam_night > 0.0) {
		for (int j = 0; j < 3; j++) { smear += texture(fam_lamps, (spot.xz + wave * 12.0 - vec2(0.0, 2.5 + float(j)) + 50.0) / 190.0).rgb; }
		smear = vec3(1.0, 0.70, 0.38) * pow(min(smear.r / 3.0 * 1.3, 1.0), 2.4) * 0.62 * fam_night;
	}
	ALBEDO = found + smear * 1.5;
	ALPHA = clamp(damp * skim * mix(plain, 1.0, max(caught, clamp(smear.r * 1.5, 0.0, 1.0))), 0.0, 1.0) * amount;
}
