shader_type spatial;
render_mode specular_disabled;
#include "common.gdshaderinc"
// r = hauteur, g = herbe, b = pavés, a = sable (+) ou flaque (-)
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
	vec4 d = texture(data, duv);
	vec3 g = grass_tint(wp.xz);
	float wob = (vnoise(wp.xz * 1.7) - .5) * .7 + (vnoise(wp.xz * 5.) - .5) * .3;
	float dirt = 1. - smoothstep(.30, .42, d.g + wob * .28);
	vec3 soil = mix(srgb(vec3(.70, .57, .42)), srgb(vec3(.78, .66, .49)), step(.5, vnoise(wp.xz * 2.3)));
	vec3 c = mix(g * .82, soil, dirt);
	// Sable, plus sombre près de l'eau
	float sand = smoothstep(.35, .55, d.a + wob * .3);
	vec3 sc = mix(srgb(vec3(.93, .84, .66)), srgb(vec3(.88, .77, .58)), step(.55, vnoise(wp.xz * 1.3))); sc *= mix(.72, 1., smoothstep(.12, .42, wp.y));
	c = mix(c, sc, sand);
	// Pavés irréguliers
	float pave = smoothstep(.42, .52, d.b + wob * .10);
	float joint = 0.;
	if (pave > 0.) {
		vec2 s = wp.xz / vec2(.52, .34); s.x += .5 * mod(floor(s.y), 2.) + .25 * hash21(vec2(floor(s.y), 5.)); s += (vec2(vnoise(wp.xz * 2.1), vnoise(wp.xz * 2.1 + 30.)) - .5) * .16;
		vec2 id = floor(s), f = abs(fract(s) - .5); float h = hash21(id);
		joint = smoothstep(.40, .47, max(f.x, f.y)) * (1. - smoothstep(25., 70., length(VERTEX)));
		vec3 st = mix(srgb(vec3(.66, .63, .61)), srgb(vec3(.78, .73, .67)), h); st = mix(st, srgb(vec3(.60, .60, .66)), step(.82, h) * .7);
		st = mix(st, g * .55 + srgb(vec3(.30, .28, .26)) * .6, joint * .75);
		c = mix(c, st, pave); dirt = max(dirt, pave);
		n = normalize(n + vec3(h - .5, 0., fract(h * 9.) - .5) * .05 * pave * (1. - joint));
	}
	// Mouillé : couleurs profondes, reflets du ciel, flaques
	float bare = max(max(dirt, pave), sand * .6);
	vec2 wo = (vec2(vnoise(wp.xz * 1.1), vnoise(wp.xz * 1.1 + 40.)) - .5) * 1.9 + (vec2(vnoise(wp.xz * 3.7 + 9.), vnoise(wp.xz * 3.7 + 70.)) - .5) * .7;
	float pd = -texture(data, duv + wo * px / m).a; float puddle = smoothstep(.30, .35, pd) * smoothstep(.15, .7, g_wet);
	float wet = g_wet * mix(.35, 1., bare);
	c *= mix(1., .62, wet);
	vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz); vec3 e = vec3(0.);
	if (wet > .01) {
		vec3 rn = mix(n, vec3(0., 1., 0.), puddle);
		if (g_rain > .02 && length(VERTEX) < 26.) {
			vec2 q = wp.xz * 2.1; float r = hash21(floor(q)); float t = fract(TIME * 1.3 + r * 7.); vec2 o = fract(q) - .5; float l = length(o);
			rn = normalize(rn + vec3(o.x, 0., o.y) / (l + .01) * smoothstep(.07, 0., abs(l - t * .45)) * (1. - t) * .5 * g_rain * max(puddle, pave * .4));
		}
		rn = normalize(rn + vec3(wob, 0., vnoise(wp.xz * 3.3) - .5) * .10 * (1. - puddle));
		float fr = pow(1. - clamp(dot(rn, vw), 0., 1.), 3.);
		vec3 rf = reflect(-vw, rn); rf.y = abs(rf.y);
		float k = mix(bare * (.06 + .55 * fr) * (1. - joint * .5), .30 + .65 * fr, puddle) * g_wet;
		vec3 sk = sky_gradient(rf); float band = smoothstep(.50, .56, vnoise(wp.xz * vec2(1.5, 1.1) + TIME * .10)); sk = mix(sk, sk * mix(.50, .74, band), puddle); e = sk * k + g_horizon.rgb * .20 * g_wet * smoothstep(.27, .31, pd) * (1. - smoothstep(.31, .36, pd)) * smoothstep(.15, .7, g_wet); c *= 1. - k * .7;
	}
	ALBEDO = c; EMISSION = e;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	METALLIC = 0.; ROUGHNESS = 1.;
	SPECULAR = clamp(g_wet * bare + puddle, 0., 1.);
	AO = 1.;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(.25, .7, ATTENUATION) * (.50 + .38 * smoothstep(.0, .3, dot(NORMAL, LIGHT)));
	else {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (.35 + .5 * clamp(dot(NORMAL, LIGHT), 0., 1.));
		// Les lanternes s'étirent sur le sol mouillé
		if (g_wet > .02) { vec3 h = normalize(LIGHT + VIEW); float s = pow(clamp(dot(NORMAL, h), 0., 1.), 90.); SPECULAR_LIGHT += LIGHT_COLOR / PI * ATTENUATION * smoothstep(.12, .5, s) * 1.6 * g_wet; }
	}
}
