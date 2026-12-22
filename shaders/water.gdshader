shader_type spatial;
render_mode specular_disabled, cull_disabled, depth_draw_never;
#include "common.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float calm = 0.;      // 0 mer, 1 étang et rizière
uniform vec4 shallow : source_color = vec4(.42, .80, .74, 1.);
uniform vec4 deep : source_color = vec4(.10, .36, .55, 1.);
uniform float paddy = 0.;
uniform vec2 flow = vec2(0.);
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment() {
	float d = textureLod(depth_tex, SCREEN_UV, 0.).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., d, 1.); v.xyz /= v.w;
	vec3 floorp = (INV_VIEW_MATRIX * vec4(v.xyz, 1.)).xyz;
	float depth = max(0., wp.y - floorp.y);
	float dist = length(VERTEX);
	vec2 p = wp.xz + flow * TIME;
	float w1 = vnoise(p * .55 + TIME * vec2(.35, .22)), w2 = vnoise(p * 1.7 - TIME * vec2(.45, -.3));
	float amp = mix(.16, .035, calm) * (1. - smoothstep(60., 400., dist) * .6);
	vec2 g = vec2(w1 - vnoise(p * .55 + vec2(.35, 0.) + TIME * vec2(.35, .22)), w1 - vnoise(p * .55 + vec2(0., .35) + TIME * vec2(.35, .22))) * 1.6 + (vec2(w2, vnoise(p * 1.7 + 9. - TIME * .4)) - .5) * .5;
	if (g_rain > .02 && dist < 30.) {      // ronds de pluie
		vec2 c = wp.xz * 1.6; vec2 id = floor(c); float r = hash21(id); float t = fract(TIME * 1.1 + r * 7.); float l = length(fract(c) - .5 - (r - .5) * .4);
		g += normalize(fract(c) - .5) * smoothstep(.06, .0, abs(l - t * .45)) * (1. - t) * 3. * g_rain;
	}
	vec3 n = normalize(vec3(g.x * amp * 3., 1., g.y * amp * 3.));
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz);
	vec3 r = reflect(-view, n); r.y = abs(r.y);
	float fres = mix(.06, .92, pow(1. - clamp(dot(n, view), 0., 1.), 3.2));
	vec3 light = g_sun_col.rgb * .55 + g_mid.rgb * .55;
	if (paddy > .5) fres = mix(.30, .95, pow(1. - clamp(dot(n, view), 0., 1.), 2.));
	vec3 body = mix(shallow.rgb, deep.rgb, smoothstep(.1, 3.2, depth)) * light;
	vec3 col = mix(body, sky_gradient(r), fres);
	// Éclats du soleil et de la lune en touches de pinceau
	vec3 ld = g_night > .5 ? normalize(vec3(-g_sun_dir.x, max(-g_sun_dir.y, .08), -g_sun_dir.z)) : normalize(vec3(g_sun_dir.x, max(g_sun_dir.y, .05), g_sun_dir.z));
	float sp = pow(max(dot(normalize(vec3(r.x, r.y * .55, r.z)), normalize(vec3(ld.x, ld.y * .55, ld.z))), 0.), 160.);
	float dash = step(.60, vnoise(vec2(dot(p, vec2(.8, .2)) * 1.3, dot(p, vec2(-.2, .8)) * 3.) + TIME * .7) * .6 + w2 * .4);
	col += g_sun_col.rgb * smoothstep(.10, .35, sp) * (.25 + dash) * 1.2 * (1. - g_rain);
	// Écume : trois lignes qui respirent vers le rivage
	float shore = 1. - calm;
	float wave = sin(depth * 5.5 + TIME * .9 + vnoise(wp.xz * .22) * 7.);
	float foam = smoothstep(.72, .90, wave + (w2 - .5) * .7) * (1. - smoothstep(.15, 1.1, depth)) * shore;
	foam = max(foam, (1. - smoothstep(.04, .13 + .05 * w2, depth)) * mix(.85, .35, calm));
	col = mix(col, (g_cloud_lit.rgb * .8 + .2) * mix(1., .5, g_night), foam * .9);
	ALBEDO = vec3(0.); EMISSION = col;
	ALPHA = clamp(smoothstep(0., .06, depth) * mix(.55, .97, smoothstep(.0, mix(1.4, .7, calm), depth)) + fres * .4 + foam, 0., 1.) ;
	if (paddy > .5) ALPHA = clamp(.55 + fres * .6, 0., 1.);
	ROUGHNESS = 1.;
}
void light() {}
