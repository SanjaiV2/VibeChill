shader_type sky;
#include "common.gdshaderinc"
void sky() {
	vec3 d = EYEDIR;
	vec3 col = sky_gradient(d);
	float day = smoothstep(-.10, .02, g_sun_dir.y);
	if (!AT_CUBEMAP_PASS) {
		// Soleil : un disque net et un halo
		float s = distance(d, g_sun_dir);
		vec3 sc = g_sun_col.rgb;
		col += sc * exp(-s * 8.) * .32 * day * (1. - g_rain);
		col = mix(col, mix(sc, vec3(1., .93, .8), .55) * 1.9, (1. - smoothstep(.034, .037, s)) * day * (1. - g_rain * .95));
		// Lune
		vec3 md = normalize(vec3(-g_sun_dir.x, max(-g_sun_dir.y, -.2), -g_sun_dir.z));
		float m = distance(d, md);
		float disc = 1. - smoothstep(.036, .038, m);
		float crater = vnoise(d.xy * 70.) * .12;
		col += vec3(.55, .65, .9) * exp(-m * 7.) * .22 * g_night;
		col = mix(col, vec3(1.25, 1.22, 1.08) - crater, disc * g_night * (1. - g_rain * .9));
		// Etoiles
		if (g_night > .01 && d.y > 0.) {
			vec2 q = d.xz / (1. + d.y) * 95.;
			for (int k = 0; k < 2; k++) {
				vec2 id = floor(q), f = fract(q) - .5;
				float r = hash21(id + float(k) * 91.);
				vec2 o = (vec2(hash21(id + 3.), hash21(id + 9.)) - .5) * .6;
				float tw = .65 + .35 * sin(TIME * (1. + r * 3.) + r * 40.);
				float st = (1. - smoothstep(.0, .05 + .07 * fract(r * 57.), length(f - o))) * step(.80, r) * tw;
				col += mix(vec3(.7, .8, 1.), vec3(1., .9, .75), fract(r * 13.)) * st * g_night * smoothstep(.02, .3, d.y) * (1. - g_rain) * 1.3;
				q *= 1.9;
			}
			float mw = vnoise(d.xz * 5. + 4.) * vnoise(d.xz * 13.);
			col += vec3(.25, .28, .5) * mw * exp(-pow((d.x * .6 + d.z * .8) * 3.2, 2.)) * .35 * g_night * (1. - g_rain);
		}
	}
	COLOR = col;
}
