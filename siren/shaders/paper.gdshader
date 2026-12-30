shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// Everything in town is made of paper and card: a soft fiber grain, calmer colors, and a pale line where a shape was cut out.
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform sampler2D picture : source_color, hint_default_white, repeat_enable, filter_linear_mipmap;
uniform int use_picture = 0;     // 1 = the model's own picture, 2 = a painted pattern wrapped around the shape
uniform bool tinted = false;     // color comes from each copy of the shape
uniform int cut = 0;             // 1 = box, 2 = cylinder
uniform float cut_width = 0.055;
uniform float calm = 1.0;       // how much of the color is kept
uniform float glow = 0.0;
uniform float wet = 0.0;
uniform float soap = 0.0;       // foam and water: no grain, a bright rim and a wet shine
uniform bool panes = false;      // a building whose windows light up after dark
#include "night.gdshaderinc"
varying vec3 at;
varying vec3 way;
varying vec3 big;
varying vec3 spot;
varying vec3 side;

void vertex() {
	if (!OUTPUT_IS_SRGB) { COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb)); }
	at = VERTEX;
	way = NORMAL;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	big = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec3 n = abs(way);
	vec3 p = at * big;
	int face = (n.x > n.y && n.x > n.z) ? 0 : (n.y > n.z ? 1 : 2);
	vec2 uv = face == 0 ? p.zy : (face == 1 ? p.xz : p.xy);
	vec3 c = albedo_color.rgb;
	if (tinted) { c *= COLOR.rgb; }
	if (use_picture == 1) { c *= texture(picture, UV).rgb; }
	if (use_picture == 2) { c *= texture(picture, uv * 0.42).rgb; }
	float grey = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(vec3(grey), c, calm) * vec3(1.03, 1.0, 0.93);
	float g = texture(grain, uv * 0.31).r;
	c *= mix(mix(0.80, 1.12, g), 1.0, soap);
	if (cut > 0) {
		vec3 d = (0.5 - abs(at)) * big;
		vec2 e = face == 0 ? d.yz : (face == 1 ? d.xz : d.xy);
		vec2 s = face == 0 ? big.yz : (face == 1 ? big.xz : big.xy);
		float near = min(e.x, e.y);
		float room = min(s.x, s.y);
		if (cut == 2) {
			near = n.y > 0.7 ? (0.5 - length(at.xz)) * min(big.x, big.z) : d.y;
			room = n.y > 0.7 ? min(big.x, big.z) : big.y;
		}
		// Little pieces get a thinner line, and slivers get none
		float w = min(cut_width, room * 0.09);
		float line = (1.0 - smoothstep(w * 0.55, w, near)) * smoothstep(0.14, 0.42, room);
		c = mix(c, vec3(0.93, 0.86, 0.72) * mix(0.9, 1.05, g), line * 0.62);
	}
	if (soap > 0.0) {
		float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float shine = pow(max(dot(NORMAL, normalize(vec3(-0.45, 0.62, 0.64))), 0.0), 26.0);
		c = mix(c, vec3(1.0), clamp(rim * rim * 0.75 + shine * 0.9, 0.0, 1.0) * soap);
	}
	ALBEDO = c * (1.0 - wet * 0.22);
	ROUGHNESS = 1.0;
	vec3 shine_on = c * glow;
	if (fam_night > 0.0) {
		// Warm light on green paper turns lime, so the grass takes the warmth and not the yellow
		vec3 lit = lamplight(spot, side);
		float green = clamp((c.g - max(c.r, c.b)) * 6.0, 0.0, 1.0);
		shine_on += mix(c, vec3(c.g * 0.86, c.g * 0.92, c.b * 1.2), green * 0.7) * lit * mix(1.0, 0.72, green) * fam_night;
		// Fresh paint shines a little under the lamps
		float near_me = (1.0 - smoothstep(2.4, 3.0, distance(spot.xz, fam_head.xz))) * smoothstep(0.35, 0.8, spot.y) * fam_head.w;
		vec3 bounce = reflect(-(INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, side);
		shine_on += vec3(0.55, 0.62, 0.85) * pow(max(dot(bounce, normalize(vec3(0.25, 0.85, 0.46))), 0.0), 14.0) * 0.16 * near_me * fam_night;
		if (panes && use_picture == 1 && UV.x > 0.69 && UV.x < 0.75 && UV.y > 0.31 && UV.y < 0.5 && abs(side.y) < 0.4) {
			vec3 room = floor(vec3(spot.x + spot.z, spot.y, spot.z - spot.x) / vec3(1.7, 1.5, 1.7));
			float who = fract(sin(dot(room, vec3(12.98, 78.23, 37.7))) * 43758.5);
			vec3 home = mix(vec3(1.0, 0.62, 0.24), vec3(1.0, 0.82, 0.48), fract(who * 7.0));
			shine_on += home * (who > 0.36 ? 0.95 : 0.05) * fam_night;
		}
	}
	EMISSION = shine_on;
}
