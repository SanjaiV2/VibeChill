shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "common.gdshaderinc"
uniform sampler2D data : filter_linear, repeat_disable;
uniform vec2 origin;
uniform float size = 64.;
uniform float res = 64.;
uniform float far = 110.;
varying float v_t;
varying vec3 v_col;
varying float v_gust;
void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz;
	vec2 uv = ((root.xz - origin) / size * res + 1.5) / (res + 3.);
	vec4 d = textureLod(data, uv, 0.);
	float dist = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	float rnd = hash21(root.xz * 7.3);
	float amount = smoothstep(.45, .85, d.g + (rnd - .5) * .3);
	float tall = mix(.55, 1.25, smoothstep(.3, .8, vnoise(root.xz * .09)));
	float s = amount * tall * (.75 + .5 * rnd) * (1. - smoothstep(far * .75, far, dist));
	v_t = UV.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - root;
	w.xz *= mix(1., 2.6, smoothstep(12., 80., dist)); // moins de brins au loin, mais plus larges
	w *= s;
	// Le vent avance en grandes vagues dans l'herbe
	vec2 wd = normalize(vec2(1., .45));
	float gust = vnoise(root.xz * .055 - wd * TIME * .62) * .7 + vnoise(root.xz * .16 - wd * TIME * 1.1) * .3;
	gust = smoothstep(.38, .85, gust);
	float bend = v_t * v_t * (.10 + gust * .42 + sin(TIME * 2.6 + rnd * 6.28 + root.x) * .045) * g_wind * tall * amount;
	w.xz += wd * bend;
	w.y -= bend * .35;
	vec2 away = root.xz - g_player.xz;
	float near = (1. - smoothstep(.12, .62, length(away))) * step(abs(d.r - g_player.y), 1.);
	w.xz += normalize(away + .001) * near * v_t * .3;
	w.y *= 1. - near * .6;
	vec3 p = root + w;
	p.y = d.r - .03 + w.y - step(s, .02) * 5.;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * normalize(vec3(-.25 * wd.x * gust, 1., -.25 * wd.y * gust)));
	v_gust = gust;
	v_col = grass_tint(root.xz) * (.92 + .16 * UV.x);
}
void fragment() {
	vec3 tip = v_col * 1.28 + srgb(vec3(.32, .30, .10)) * .35;
	ALBEDO = mix(v_col * .72, tip, smoothstep(.0, 1., v_t)) * (1. + v_gust * v_t * .30);
	ROUGHNESS = 1.;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float sh = smoothstep(.25, .7, ATTENUATION);
		float back = pow(clamp(dot(-VIEW, LIGHT) * .5 + .5, 0., 1.), 3.); // lumière à travers les brins
		float up = clamp(dot(NORMAL, LIGHT), 0., 1.);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * sh * (.55 + .30 * smoothstep(.0, .3, up) + back * v_t * .75);
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * .6;
	}
}
