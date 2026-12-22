shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "common.gdshaderinc"
uniform sampler2D data : filter_linear, repeat_disable;
uniform vec2 origin;
uniform float size = 64.;
uniform float res = 64.;
varying vec3 c;
void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz;
	vec4 d = textureLod(data, ((root.xz - origin) / size * res + 1.5) / (res + 3.), 0.);
	float dist = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	float patchy = smoothstep(.56, .70, vnoise(root.xz * .07 + 40.) * .7 + vnoise(root.xz * .31) * .3);
	float s = smoothstep(.5, .9, d.g) * patchy * (1. - smoothstep(55., 70., dist)) * .62 * mix(1., 1.7, smoothstep(10., 50., dist));
	vec3 w = ((MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - root) * s;
	float gust = smoothstep(.38, .85, vnoise(root.xz * .055 - normalize(vec2(1., .45)) * TIME * .62));
	w.xz += normalize(vec2(1., .45)) * VERTEX.y * VERTEX.y * (.15 + gust * .5 + sin(TIME * 2.4 + root.x * 3.) * .08) * g_wind * s;
	vec3 p = root + w; p.y = d.r + w.y + VERTEX.y * s * .45 - step(s, .05) * 5.;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0., 1., 0.));
	float k = vnoise(root.xz * .045 + 11.) + hash21(root.xz) * .16;
	vec3 petal = k < .42 ? vec3(1., .97, .93) : k < .60 ? srgb(vec3(1., .82, .30)) : k < .78 ? srgb(vec3(.98, .62, .70)) : srgb(vec3(.66, .60, .95));
	c = COLOR.r > .5 ? petal * (.86 + .14 * COLOR.b) : COLOR.g > .5 ? srgb(vec3(.98, .70, .22)) : grass_tint(root.xz);
}
void fragment() { ALBEDO = c; ROUGHNESS = 1.; }
void light() { DIFFUSE_LIGHT += LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? smoothstep(.25, .7, ATTENUATION) * .95 : ATTENUATION * .6); }
