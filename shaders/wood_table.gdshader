shader_type spatial;
// ART-01, ART-05: mesa de madeira nogueira/mel com tábuas de 15 cm, chanfro fino,
// veios nítidos de 0,2 a 0,8 cm, nós raros e verniz acetinado.

uniform vec3 wood_light : source_color = vec3(0.49, 0.39, 0.28);
uniform vec3 wood_mid : source_color = vec3(0.38, 0.30, 0.21);
uniform vec3 wood_dark : source_color = vec3(0.26, 0.20, 0.14);
uniform float plank_width = 15.0;

varying vec3 world_pos;

float hash11(float p) {
	return fract(sin(p * 127.1 + 31.7) * 43758.5453123);
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

// Ondas suaves em baixa frequência para encurvar os anéis ao longo da tábua.
float grain_warp(vec2 p) {
	float w = 0.0;
	w += 0.55 * sin(p.x * 0.048 + cos(p.y * 0.14 + 0.7));
	w += 0.30 * cos(p.x * 0.115 - p.y * 0.22 + 1.9);
	w += 0.15 * sin(p.x * 0.230 + p.y * 0.31 - 0.8);
	return w;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float plank_id = floor(world_pos.z / plank_width);
	float plank_u = fract(world_pos.z / plank_width);
	float plank_z = plank_u * plank_width;
	float plank_tone = hash11(plank_id);
	float plank_seed = hash11(plank_id + 19.3);

	// Atenuação por derivada de tela evita moiré nos veios finos quando vistos de longe.
	float px_cm = max(length(fwidth(world_pos.xz)), 0.01);
	float fine_fade = 1.0 - smoothstep(0.18, 0.65, px_cm);
	float mid_fade = 1.0 - smoothstep(0.45, 1.40, px_cm);

	// Nós raros: no máximo um por segmento longo de tábua, em poucas tábuas.
	float seg_len = 115.0;
	float seg_x = world_pos.x + plank_seed * 67.0;
	float seg_id = floor(seg_x / seg_len);
	float knot_roll = hash21(vec2(plank_id, seg_id));
	float knot_dark = 0.0;
	float knot_push = 0.0;
	if (knot_roll < 0.28) {
		float kx = (seg_id + 0.25 + 0.50 * hash21(vec2(plank_id + 5.0, seg_id))) * seg_len;
		float kz = (0.28 + 0.44 * hash21(vec2(plank_id + 11.0, seg_id))) * plank_width;
		vec2 kd = vec2((seg_x - kx) * 0.42, plank_z - kz);
		float r2 = dot(kd, kd);
		knot_push = sign(kd.y + 0.001) * exp(-r2 * 0.32) * 1.45;
		knot_dark = exp(-r2 * 1.25) * 0.55;
	}

	// Veios finos (0,2 a 0,8 cm) com anéis contínuos ao longo do eixo X.
	vec2 warp_in = vec2(world_pos.x + plank_seed * 80.0, plank_z + plank_tone * 11.0);
	float warp = grain_warp(warp_in) * 1.65 + knot_push;
	float z_ring = plank_z + warp;

	// Anéis principais (~0,55 cm) e fibras finas (~0,24 cm), ambos de baixo contraste.
	float ring_a = sin(z_ring * 11.2 + plank_seed * 6.28);
	float ring_b = sin(z_ring * 17.8 + sin(world_pos.x * 0.07 + plank_tone * 5.0) * 1.6);
	float rings = smoothstep(-0.75, 0.75, ring_a * 0.65 + ring_b * 0.35);
	float grain = mix(0.5, rings, mid_fade * 0.85);
	if (fine_fade > 0.005) {
		float fiber = sin(z_ring * 26.5 + sin(world_pos.x * 0.19 + z_ring * 0.9) * 1.1);
		grain = mix(grain, fiber * 0.5 + 0.5, fine_fade * 0.28);
	}

	// Leve variação de tom entre tábuas, sem ficar vibrante nem avermelhado.
	vec3 plank_base = mix(wood_mid, wood_light, 0.25 + plank_tone * 0.45);
	vec3 col = mix(wood_dark, plank_base, 0.68 + grain * 0.32);
	col = mix(col, wood_dark * 0.78, knot_dark);

	// Junta entre tábuas: chanfro fino e escuro (~0,22 cm) com leve inclinação de normal.
	float dist_low = plank_z;
	float dist_high = plank_width - plank_z;
	float edge_dist = min(dist_low, dist_high);
	float groove_w = max(0.22, px_cm * 1.2);
	float groove = smoothstep(0.0, groove_w, edge_dist);
	col = mix(wood_dark * 0.42, col, mix(0.32, 1.0, groove));

	// Inclinação sutil na normal no chanfro da junta e micro-relevo no veio.
	float bevel_slope = (1.0 - smoothstep(0.0, groove_w * 1.8, edge_dist));
	float bevel_sign = dist_low < dist_high ? -1.0 : 1.0;
	float grain_slope = cos(z_ring * 11.2 + plank_seed * 6.28) * 0.018 * fine_fade;
	vec3 world_bump = vec3(0.0, 0.0, bevel_sign * bevel_slope * 0.28 + grain_slope);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(world_bump, 0.0)).xyz);

	// Verniz acetinado (~0,40) com reflexo amplo da luz dourada.
	ALBEDO = col;
	ROUGHNESS = mix(0.43, 0.35, grain * 0.6 + groove * 0.4);
	SPECULAR = 0.55;
	METALLIC = 0.0;
}
