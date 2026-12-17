shader_type spatial;
// ART-01, ART-05: gramado pintado de maquete com variação suave de verde, flocado fino
// orgânico de 0,1 a 0,3 cm na normal e na rugosidade, e margem levemente mais clara fora do Chão.

uniform vec3 grass_base : source_color = vec3(0.37, 0.56, 0.25);
uniform vec3 grass_warm : source_color = vec3(0.44, 0.61, 0.27);
uniform vec3 grass_deep : source_color = vec3(0.33, 0.52, 0.24);
uniform vec3 grass_margin : source_color = vec3(0.46, 0.59, 0.32);
uniform vec3 grass_rim : source_color = vec3(0.33, 0.46, 0.24);
uniform vec2 world_size = vec2(100.0, 60.0);

varying vec3 world_pos;
varying vec3 world_norm;

// Manchas pequenas e suaves de pintura, sem contraste forte de sombra de nuvem.
float meadow_patches(vec2 p) {
	vec2 q = p + vec2(
		sin(p.y * 0.16 + 1.1) * 2.1 + cos(p.x * 0.13 - 0.7) * 1.8,
		cos(p.x * 0.15 + 2.3) * 2.1 + sin(p.y * 0.12 + 0.4) * 1.8
	);
	float w = 0.0;
	w += 0.34 * sin(q.x * 0.21 + q.y * 0.12 + 0.6);
	w += 0.30 * cos(q.x * 0.14 - q.y * 0.24 + 2.0);
	w += 0.22 * sin(q.x * 0.34 - q.y * 0.28 - 1.1);
	w += 0.14 * cos(q.x * 0.46 + q.y * 0.39 + 0.9);
	return clamp(w * 0.5 + 0.5, 0.0, 1.0);
}

// Flocado orgânico em pontinhos macios de 0,14 a 0,28 cm com frequências incomensuráveis
// e leve distorção de domínio para não formar trama regular de tecido.
vec3 flock_sample(vec2 p) {
	vec2 q = p + vec2(
		sin(p.y * 2.3 + cos(p.x * 1.7 + 0.6)) * 0.26,
		cos(p.x * 2.1 - sin(p.y * 1.9 - 0.8)) * 0.26
	);
	const vec2 D0 = vec2(0.992, 0.126);
	const vec2 D1 = vec2(0.731, 0.682);
	const vec2 D2 = vec2(0.191, 0.982);
	const vec2 D3 = vec2(-0.423, 0.906);
	const vec2 D4 = vec2(-0.875, 0.485);

	float h = 0.0;
	vec2 grad = vec2(0.0);

	float a0 = dot(q, D0) * 22.5 + 0.3;
	float a1 = dot(q, D1) * 26.8 + 1.7;
	float a2 = dot(q, D2) * 30.4 + 3.1;
	float a3 = dot(q, D3) * 24.7 + 4.4;
	float a4 = dot(q, D4) * 28.9 + 5.8;
	h += (cos(a0) + cos(a1) + cos(a2) + cos(a3) + cos(a4)) * 0.12;
	grad -= (sin(a0) * D0 + sin(a1) * D1 + sin(a2) * D2 + sin(a3) * D3 + sin(a4) * D4) * 0.12;

	float b0 = dot(q, D1) * 41.2 + 2.2;
	float b1 = dot(q, D3) * 46.7 + 0.9;
	float b2 = dot(q, D0) * 38.5 + 4.1;
	float b3 = dot(q, D4) * 44.1 + 5.3;
	float b4 = dot(q, D2) * 49.3 + 1.5;
	h += (cos(b0) + cos(b1) + cos(b2) + cos(b3) + cos(b4)) * 0.08;
	grad -= (sin(b0) * D1 + sin(b1) * D3 + sin(b2) * D0 + sin(b3) * D4 + sin(b4) * D2) * 0.08;

	return vec3(clamp(h * 0.5 + 0.5, 0.0, 1.0), grad.x, grad.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float px_cm = max(length(fwidth(world_pos.xz)), 0.01);
	// Flocado (0,14–0,28 cm) aparece de perto e desliga na vista geral, abaixo do limite de Nyquist.
	float flock_fade = 1.0 - smoothstep(0.045, 0.105, px_cm);

	float patch_mix = smoothstep(0.18, 0.82, meadow_patches(world_pos.xz));
	vec3 col = mix(grass_deep, grass_base, smoothstep(0.08, 0.55, patch_mix));
	col = mix(col, grass_warm, smoothstep(0.45, 0.92, patch_mix) * 0.65);

	// Faixa da margem fora do Chão (0..100 x 0..60) em verde mais claro e seco com transição suave.
	vec2 half_world = world_size * 0.5;
	vec2 delta = abs(world_pos.xz - half_world) - half_world;
	float signed_dist = length(max(delta, vec2(0.0))) + min(max(delta.x, delta.y), 0.0);
	float margin_t = smoothstep(-0.7, 2.0, signed_dist);
	col = mix(col, grass_margin, margin_t * 0.68);

	// Flocado de maquete: age quase só na normal e na rugosidade; pula de longe para poupar GPU.
	float flock_h = 0.5;
	if (flock_fade > 0.005) {
		vec3 flock = flock_sample(world_pos.xz);
		flock_h = flock.x;
		col *= 0.99 + flock_h * 0.02 * flock_fade;
		vec3 world_bump = vec3(flock.y, 0.0, flock.z) * (0.24 * flock_fade);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(world_bump, 0.0)).xyz);
	}

	// Borda arredondada do tapete de grama levemente mais profunda onde encontra a madeira.
	float rim_factor = smoothstep(0.65, 0.99, world_norm.y);
	col = mix(grass_rim, col, rim_factor);

	ALBEDO = col;
	ROUGHNESS = mix(0.79, 0.94, flock_h * flock_fade * 0.85 + 0.08);
	SPECULAR = 0.22;
	METALLIC = 0.0;
}
