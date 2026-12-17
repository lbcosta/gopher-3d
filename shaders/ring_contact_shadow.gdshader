shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
// ART-11: sombra de contato suave sob o aro de resina para assentá-lo na grama.

uniform float mid_radius = 1.225;
uniform float tube_radius = 0.175;
uniform float quad_half_extent = 1.85;
uniform vec3 shadow_tint : source_color = vec3(0.08, 0.14, 0.05);
uniform float shadow_strength = 0.44;

varying vec2 ring_xz;

void vertex() {
	ring_xz = (UV * 2.0 - vec2(1.0)) * quad_half_extent;
}

void fragment() {
	float radial = length(ring_xz);
	float dist = abs(radial - mid_radius);
	// Pico sob a linha de contato do toro, suavizando para fora e para dentro.
	float inner_falloff = smoothstep(tube_radius * 1.45, tube_radius * 0.25, dist);
	float soft_halo = smoothstep(tube_radius * 2.35, 0.0, dist);
	float mask = clamp(inner_falloff * 0.72 + soft_halo * 0.28, 0.0, 1.0);
	float alpha = mask * shadow_strength;
	if (alpha <= 0.002) {
		discard;
	}
	ALBEDO = shadow_tint;
	ALPHA = alpha;
}
