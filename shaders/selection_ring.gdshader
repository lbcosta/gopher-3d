shader_type spatial;
// ART-11, UI-06: aro de resina creme dourado com volume, brilho satinado largo em cima
// e lado de baixo mais escuro, sem emissão.

uniform vec3 color_top : source_color = vec3(0.98, 0.84, 0.44);
uniform vec3 color_mid : source_color = vec3(0.86, 0.64, 0.24);
uniform vec3 color_bottom : source_color = vec3(0.54, 0.36, 0.13);

varying vec3 local_norm;

void vertex() {
	local_norm = normalize(NORMAL);
}

void fragment() {
	vec3 n = normalize(local_norm);
	// Gradiente vertical na seção redonda: topo creme dourado, parte de baixo mais escura
	// e quente, para o volume do toro continuar nítido mesmo na sombra.
	float upper = smoothstep(-0.05, 0.82, n.y);
	float lower = smoothstep(-0.85, 0.15, n.y);
	vec3 col = mix(color_bottom, color_mid, lower);
	col = mix(col, color_top, upper);

	ALBEDO = col;
	// Brilho satinado largo no topo, mais fosco no contato com a grama.
	ROUGHNESS = mix(0.46, 0.27, upper);
	SPECULAR = 0.62;
	CLEARCOAT = mix(0.10, 0.40, upper);
	CLEARCOAT_ROUGHNESS = 0.24;
	METALLIC = 0.0;
	AO = mix(0.45, 1.0, lower);
}
