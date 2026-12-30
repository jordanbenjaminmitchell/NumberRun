// The night is one set of numbers for the whole town (Night.gd): lamp light, the headlights, and the two beams on the roof
global uniform float fam_night;
global uniform sampler2D fam_lamps : hint_default_black, filter_linear, repeat_disable;
global uniform vec4 fam_head;    // where the vehicle is, and how bright its headlights are
global uniform vec4 fam_dir;     // which way it points (x and z), 1 in w for a spotlight from the air
global uniform vec4 fam_siren;   // how far round the beams are, and how bright they are
global uniform vec4 fam_beam_a;
global uniform vec4 fam_beam_b;

// Light that lands on this spot, from every lamp in town
vec3 lamplight(vec3 p, vec3 n) {
	vec3 sum = texture(fam_lamps, (p.xz + 50.0) / 190.0).rgb * 2.6 * exp(-max(p.y, 0.0) * 0.24) * (0.72 + 0.28 * n.y);
	vec3 d = p - fam_head.xyz;
	float r = length(d.xz);
	float own = smoothstep(1.7, 2.7, r);
	if (fam_dir.w > 0.5) {
		float pool = 1.0 - smoothstep(2.6, 3.3, length(d.xz - fam_dir.xz * 3.4));
		sum += vec3(1.0, 0.93, 0.74) * pool * fam_head.w * 1.5 * step(p.y, fam_head.y + 3.0);
	} else {
		float ahead = dot(d.xz, fam_dir.xz) - 1.7;
		float across = dot(d.xz, vec2(-fam_dir.z, fam_dir.x));
		float wide = 0.5 + max(ahead, 0.0) * 0.34;
		float two = (1.0 - smoothstep(wide * 0.1, wide, abs(across - 0.62 - ahead * 0.05))) + (1.0 - smoothstep(wide * 0.1, wide, abs(across + 0.62 + ahead * 0.05)));
		float facing = n.y > 0.5 ? 1.0 : 0.35 + max(-dot(n.xz, fam_dir.xz), 0.0) * 0.9;
		sum += vec3(1.0, 0.88, 0.62) * min(two, 1.3) * smoothstep(0.0, 0.5, ahead) * (1.0 - smoothstep(3.0, 12.5, ahead)) * exp(-max(d.y - 1.3, 0.0) * 1.3) * facing * fam_head.w * 1.5;
	}
	if (fam_siren.w > 0.0) {
		float a = atan(d.z, d.x) - fam_siren.x;
		float reach = (1.0 - smoothstep(5.0, 15.0, r)) / (1.0 + r * r * 0.02) * mix(0.18, 1.0, own) * fam_siren.w;
		sum += (fam_beam_a.rgb * pow(0.5 + 0.5 * cos(a), 5.0) + fam_beam_b.rgb * pow(0.5 - 0.5 * cos(a), 5.0)) * reach * 3.4;
	}
	return 1.7 * (1.0 - exp(-sum * 0.7));
}
