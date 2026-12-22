shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "common.gdshaderinc"
// Chaque carte de feuilles fait toujours face à la caméra : le feuillage reste rond et moelleux.
uniform sampler2D tex : filter_linear_mipmap;
varying vec3 vcol;
varying float shade;
void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float sc = length(MODEL_MATRIX[1].xyz);
	float id = UV2.x;
	float sway = sin(TIME * 1.3 + wp.x * .5 + wp.z * .4 + id * 3.) * .05 + sin(TIME * 3.1 + id * 20.) * .018;
	wp.xz += vec2(1., .45) * sway * g_wind * (1. + g_wind) * (wp.y - root.y) * .22;
	vec2 q = (UV - .5) * 2.; float a = id * 6.283 + sin(TIME * 1.7 + id * 31.) * .06 * g_wind;
	q = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a)) * UV2.y * sc;
	vec4 v = VIEW_MATRIX * vec4(wp, 1.);
	v.xy += q;
	POSITION = PROJECTION_MATRIX * v;
	VERTEX = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * v).xyz;
	UV = vec2((UV.x + step(.5, fract(id * 7.))) * .5, (UV.y + CUSTOM0.x) * .5);
	vcol = COLOR.rgb;
	shade = CUSTOM0.y;
}
void fragment() {
	vec4 t = texture(tex, UV);
	ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = .42;
	ALBEDO = vcol * (.80 + .34 * t.r) * mix(.72, 1.25, shade);
	ROUGHNESS = 1.;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float n = dot(NORMAL, LIGHT) * .5 + .5, sh = mix(.35, 1., smoothstep(.2, .8, ATTENUATION));
		float a = smoothstep(.40, .50, n) * .65 + smoothstep(.68, .78, n) * .60;
		float back = pow(clamp(dot(-VIEW, LIGHT), 0., 1.), 3.) * .9;
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * (a + back) * sh;
	} else DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * .5;
}
