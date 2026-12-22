shader_type spatial;
render_mode specular_disabled;
#include "common.gdshaderinc"
// r = hauteur, g = quantité d'herbe, b = distance au chemin, a = matière
uniform sampler2D data : filter_linear, repeat_disable;
uniform float size = 64.;
uniform float res = 64.;
varying vec3 wp;
varying vec2 duv;
float hgt(vec2 uv) { return textureLod(data, uv, 0.).r; }
void vertex() {
	duv = (VERTEX.xz / size * res + 1.5) / (res + 3.);
	VERTEX.y = hgt(duv);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment() {
	float px = 1. / (res + 3.), m = size / res;
	vec3 n = normalize(vec3(hgt(duv - vec2(px, 0.)) - hgt(duv + vec2(px, 0.)), 2. * m, hgt(duv - vec2(0., px)) - hgt(duv + vec2(0., px))));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	vec4 d = texture(data, duv);
	vec3 g = grass_tint(wp.xz);
	float wob = (vnoise(wp.xz * 1.7) - .5) * .7 + (vnoise(wp.xz * 5.) - .5) * .3;
	float dirt = 1. - smoothstep(.30, .42, d.g + wob * .28);
	vec3 soil = mix(srgb(vec3(.72, .58, .42)), srgb(vec3(.80, .67, .49)), step(.5, vnoise(wp.xz * 2.3)));
	ALBEDO = mix(g * .82, soil, dirt);
	ROUGHNESS = 1.;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(.25, .7, ATTENUATION) * (.50 + .38 * smoothstep(.0, .3, dot(NORMAL, LIGHT)));
	else DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (.35 + .4 * clamp(dot(NORMAL, LIGHT), 0., 1.));
}
