shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// Strips of blue paper, one behind the other, sliding slowly.
uniform vec4 deep_color : source_color = vec4(0.18, 0.46, 0.56, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.36, 0.66, 0.68, 1.0);
uniform vec4 foam_color : source_color = vec4(0.96, 0.93, 0.84, 1.0);
uniform float wave_speed : hint_range(0.1, 4.0) = 1.4;
uniform float wave_height : hint_range(0.0, 0.5) = 0.14;
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap;
#include "night.gdshaderinc"
varying vec3 at;
varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	VERTEX.y += (sin(at.x * 0.42 + t) * cos(at.z * 0.28 + t * 0.8)) * wave_height;
}

void fragment() {
	float t = TIME * wave_speed;
	float row = at.z * 0.26 + t * 0.05;
	float strip = floor(row);
	// Every strip has its own scalloped edge and slides its own way
	float slide = at.x * 0.55 + (mod(strip, 2.0) * 2.0 - 1.0) * t * 0.28 + strip * 1.7;
	float edge = 0.22 + 0.16 * abs(sin(slide));
	float f = fract(row);
	float above = step(f, edge);
	float tone = mod(strip - above, 3.0) / 2.0;
	vec3 c = mix(shallow_color.rgb, deep_color.rgb, 0.25 + tone * 0.6);
	c = mix(c, foam_color.rgb, (1.0 - smoothstep(0.018, 0.04, abs(f - edge))) * 0.75);
	c *= 1.0 - 0.22 * smoothstep(0.12, 0.0, edge - f) * above;
	float shore = 1.0 - smoothstep(0.02, 0.05 + 0.012 * sin(v_uv.y * 60.0 + t), v_uv.x);
	c = mix(c, foam_color.rgb, shore * 0.8);
	c *= mix(0.84, 1.1, texture(grain, at.xz * 0.21).r);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	if (fam_night > 0.0) {
		// Light on water breaks into little pieces
		vec3 lit = lamplight(at, vec3(0.0, 1.0, 0.0));
		float bits = 0.55 + 0.9 * smoothstep(0.35, 0.95, sin(at.x * 5.0 + sin(at.z * 3.1 + t)) * sin(at.z * 7.0 - t * 1.6 + at.x));
		EMISSION = (c * 1.1 + 0.10) * lit * bits * fam_night;
	}
}
