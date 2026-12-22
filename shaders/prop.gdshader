shader_type spatial;
render_mode specular_disabled, cull_back;
#include "common.gdshaderinc"
// Motifs dessinés à la main par le shader : tuiles, planches, pierres, papier. INSTANCE_CUSTOM.rgb = teinte, .a = hasard
uniform vec4 tint2 : source_color = vec4(0.);
varying vec3 op;
varying vec3 on;
varying flat vec4 cu;
varying flat float seed;
void vertex() {
	op = VERTEX; on = NORMAL; cu = INSTANCE_CUSTOM; if (tint2.a > .5) cu.rgb = tint2.rgb;
	seed = cu.a * 57. + MODEL_MATRIX[3].x * .37;
}
void fragment() {
	float pat = floor(UV.x * 16.), glow = floor((1. - UV.y) * 16.);
	vec3 c = COLOR.rgb; vec3 a = abs(on);
	vec2 q = a.x > .7 ? op.zy : a.y > .8 ? op.xz : op.xy;
	float aa = fwidth(q.x) + fwidth(q.y);
	float fade = 1. - smoothstep(.02, .10, aa);
	if (pat == 1. || pat == 6.) c = mix(c, cu.rgb, step(.01, cu.r + cu.g + cu.b));
	if (pat == 1.) {
		float x = abs(fract(op.x / .30) - .5) * 2.; float row = fract(op.y / .20);
		c *= 1. + (.13 * smoothstep(.35, .75, x) - .17 * smoothstep(.72, .95, 1. - x) - .10 * smoothstep(.80, .95, row)) * fade;
		c *= .92 + .14 * hash21(floor(vec2(op.x / .30, op.y / .20)) + seed);
	} else if (pat == 2. || pat == 3.) {
		float u = pat == 2. ? q.x : q.y; float w = .19; float id = floor(u / w);
		c *= .88 + .22 * hash21(vec2(id, seed)); c *= 1. - .35 * smoothstep(.40, .48, abs(fract(u / w) - .5)) * fade;
		c *= 1. - .07 * step(.5, vnoise(vec2(pat == 2. ? q.x : q.y, 0.) * 70. + vec2(0., (pat == 2. ? q.y : q.x) * 2.5))) * fade;
	} else if (pat == 4.) {
		vec2 s = q / vec2(.55, .28); s.x += floor(s.y) * .5 + .3 * hash21(vec2(floor(s.y), 2.)); vec2 f = abs(fract(s) - .5);
		c *= .84 + .28 * hash21(floor(s) + seed); c *= 1. - .30 * smoothstep(.42, .48, max(f.x, f.y)) * fade;
	} else if (pat == 5.) {
		vec2 s = abs(fract(q / vec2(.24, .30)) - .5); c = mix(c, srgb(vec3(.36, .24, .17)), smoothstep(.43, .47, max(s.x, s.y)) * fade);
	} else if (pat == 7.) { c *= .8 + .4 * step(.5, vnoise(op.xy * 22. + op.z * 17.)); }
	else if (pat == 8.) { c *= .85 + .3 * vnoise(vec2(op.x * 6., atan(op.y - .7, op.z) * 26.)); }
	// Bas des murs légèrement plus sombres, comme un lavis
	c *= mix(.86, 1., smoothstep(0., 1.6, op.y));
	c *= 1. - .16 * g_wet;
	vec3 e = vec3(0.);
	float on_night = smoothstep(.12, .55, g_night + g_rain * .35);
	if (glow == 1.) {
		float r = hash21(floor(op.xz * .7 + op.y * .33) + seed);
		float on_ = smoothstep(r * .55 + .05, r * .55 + .22, on_night) * step(r, .74);
		e = mix(srgb(vec3(1., .72, .36)), srgb(vec3(1., .86, .55)), r) * c * 1.5 * on_;
		// vitre de jour : un reflet du ciel
		if (on_ < .5) c = mix(c, g_mid.rgb * .55, .35);
	} else if (glow == 2.) e = c * srgb(vec3(1., .74, .40)) * mix(.12, 2.7, on_night);
	else if (glow == 3.) e = c * mix(.35, 1.25, on_night);
	else if (glow == 5.) e = c * srgb(vec3(1., .74, .40)) * 3.2 * step(.5, cu.r);
	else if (glow == 4.) e = c * srgb(vec3(1., .62, .45)) * mix(.12, 3.6, on_night);
	ALBEDO = c; EMISSION = e; ROUGHNESS = .5;
	vec3 up = (VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz;
	// Toits mouillés
	float wetr = g_wet * step(.3, on.y) * step(pat, 1.5) * step(.5, pat);
	if (wetr > 0.) EMISSION += sky_gradient((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.)).xyz) * wetr * (.10 + .35 * pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.));
}
#include "toon_light.gdshaderinc"
