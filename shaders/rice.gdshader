shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "common.gdshaderinc"
instance uniform vec4 tint : source_color = vec4(.45, .72, .22, 1.);
varying float t;
varying vec3 vc;
void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz; t = UV.y;
	float gust = smoothstep(.35, .85, vnoise(root.xz * .055 - normalize(vec2(1., .45)) * TIME * .62) * .7 + vnoise(root.xz * .2 - TIME * .8) * .3);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	w.xz += normalize(vec2(1., .45)) * t * t * (.05 + gust * .26) * g_wind;
	vec2 away = root.xz - g_player.xz; w.xz += normalize(away + .001) * (1. - smoothstep(.1, .5, length(away))) * t * .25;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz; NORMAL = vec3(0., 1., 0.);
	vc = tint.rgb * (.85 + .3 * vnoise(root.xz * .15)) * (1. + gust * t * .25);
}
void fragment() { ALBEDO = mix(vc * .55, vc * 1.2, t); ROUGHNESS = 1.; }
void light() {
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(.25, .7, ATTENUATION) * (.8 + pow(clamp(dot(-VIEW, LIGHT) * .5 + .5, 0., 1.), 3.) * t * .6);
	else DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * .6;
}
