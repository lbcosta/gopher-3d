shader_type spatial;
// ART-01, ART-05: base de madeira pintada de creme quente, com veio fino ao longo de
// cada lado e brilho acetinado no chanfro arredondado.

uniform vec3 paint_top : source_color = vec3(0.94, 0.87, 0.72);
uniform vec3 paint_side : source_color = vec3(0.88, 0.79, 0.62);
uniform vec3 grain_tint : source_color = vec3(0.75, 0.64, 0.46);
uniform float bottom_y = -5.0;
uniform float top_y = -0.55;

varying vec3 world_pos;
varying vec3 world_norm;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Veio corre ao longo do comprimento de cada lateral (X nas frentes, Z nos lados).
	bool on_x_side = abs(world_norm.x) > 0.55;
	float along = on_x_side ? world_pos.z : world_pos.x;
	float across = abs(world_norm.y) > 0.7
		? (on_x_side ? world_pos.x : world_pos.z)
		: world_pos.y;

	float px_cm = max(length(fwidth(world_pos)), 0.01);
	float grain_fade = 1.0 - smoothstep(0.25, 1.10, px_cm);

	float warp = sin(along * 0.075 + across * 0.35) * 0.45 + cos(along * 0.17 - 0.8) * 0.22;
	float g_coord = across + warp;
	float grain_wave = 0.60 * sin(g_coord * 9.5) + 0.40 * sin(g_coord * 17.5 + along * 0.12);
	float grain = smoothstep(-0.8, 0.8, grain_wave) * grain_fade;

	float height_t = clamp((world_pos.y - bottom_y) / max(top_y - bottom_y, 0.01), 0.0, 1.0);
	vec3 paint = mix(paint_side, paint_top, smoothstep(0.10, 0.90, height_t));
	// Tinta creme quente cobrindo a madeira sem puxar para gesso nem lilás.
	vec3 col = mix(paint, grain_tint, grain * 0.22);

	// Chanfro arredondado (normal inclinada entre topo e lateral) ganha brilho acetinado.
	float bevel_mask = smoothstep(0.15, 0.65, world_norm.y) * smoothstep(0.99, 0.55, world_norm.y);
	vec3 grain_dir = abs(world_norm.y) > 0.7
		? (on_x_side ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0))
		: vec3(0.0, 1.0, 0.0);
	float slope = cos(g_coord * 9.5) * 0.018 * grain_fade;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(grain_dir * slope, 0.0)).xyz);

	ALBEDO = col;
	ROUGHNESS = mix(0.42, 0.28, bevel_mask * 0.75 + grain * 0.15);
	SPECULAR = 0.50;
	CLEARCOAT = mix(0.16, 0.32, bevel_mask);
	CLEARCOAT_ROUGHNESS = 0.26;
	METALLIC = 0.0;
}
