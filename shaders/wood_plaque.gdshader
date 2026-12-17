shader_type canvas_item;
// ART-11, UI-05: acabamento de plaquinha de madeira pintada com veio discreto de baixo
// contraste e chanfro superior claro / inferior escuro para dar espessura.

uniform vec2 plaque_size = vec2(80.0, 28.0);
uniform float corner_radius = 9.0;

varying vec2 local_pos;

float sd_rounded_box(vec2 p, vec2 half_size, float radius) {
	vec2 q = abs(p) - half_size + vec2(radius);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

vec2 sd_rounded_box_normal(vec2 p, vec2 half_size, float radius) {
	float eps = 0.5;
	float dx = sd_rounded_box(p + vec2(eps, 0.0), half_size, radius)
		- sd_rounded_box(p - vec2(eps, 0.0), half_size, radius);
	float dy = sd_rounded_box(p + vec2(0.0, eps), half_size, radius)
		- sd_rounded_box(p - vec2(0.0, eps), half_size, radius);
	vec2 g = vec2(dx, dy);
	float len = length(g);
	return len > 0.0001 ? g / len : vec2(0.0, 1.0);
}

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec4 base = COLOR;
	// A sombra curta do StyleBoxFlat chega semitransparente; passa intacta.
	if (base.a < 0.85) {
		COLOR = base;
	} else {
		vec2 half_size = plaque_size * 0.5;
		vec2 p = local_pos - half_size;
		float r = min(corner_radius, min(half_size.x, half_size.y));
		float d = sd_rounded_box(p, half_size, r);

		// Veio horizontal discreto e de baixo contraste.
		float warp = sin(local_pos.x * 0.095) * 1.6 + cos(local_pos.x * 0.21 + 1.2) * 0.7;
		float g_coord = local_pos.y + warp;
		float grain_a = sin(g_coord * 1.35);
		float grain_b = sin(g_coord * 2.75 + local_pos.x * 0.05);
		float grain = smoothstep(-0.85, 0.85, grain_a * 0.65 + grain_b * 0.35);

		float v_t = clamp(local_pos.y / max(plaque_size.y, 1.0), 0.0, 1.0);
		vec3 col = base.rgb * mix(1.07, 0.91, v_t);
		col = mix(col * 0.92, col * 1.06, grain);

		// Chanfro para espessura física: borda superior clara e inferior escura.
		vec2 edge_n = sd_rounded_box_normal(p, half_size, r);
		float top_edge = smoothstep(-2.4, -0.35, d) * smoothstep(-0.1, -0.85, edge_n.y);
		float bottom_edge = smoothstep(-3.0, -0.35, d) * smoothstep(0.1, 0.85, edge_n.y);
		float side_edge = smoothstep(-1.4, -0.3, d) * (1.0 - abs(edge_n.y));

		vec3 top_highlight = mix(col * 1.32, vec3(0.95, 0.87, 0.73), 0.22);
		vec3 bottom_shadow = col * 0.52;
		vec3 side_shade = col * 0.86;

		col = mix(col, side_shade, side_edge * 0.55);
		col = mix(col, top_highlight, top_edge * 0.82);
		col = mix(col, bottom_shadow, bottom_edge * 0.90);

		COLOR = vec4(col, base.a);
	}
}
