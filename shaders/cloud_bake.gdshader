shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Fabrique les nuages une fois pour toutes : un vrai petit volume éclairé, ensuite rendu en aplats.
uniform float seed = 1.;
uniform float flat_top = 0.;
uniform vec4 puffs[14];
float h31(vec3 p) { p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float bil(vec3 p) { return abs(n3(p) * 2. - 1.); } // bosses rondes, façon chou-fleur
float dens(vec3 p) {
	float d = 1e3;
	for (int i = 0; i < 14; i++) {
		float q = length((p - puffs[i].xyz) * vec3(1., 1.12, 1.)) - puffs[i].w;
		float h = clamp(.5 + .5 * (d - q) / .07, 0., 1.);
		d = mix(d, q, h) - .07 * h * (1. - h);
	}
	vec3 s = p + seed * 13.7;
	d -= (1. - bil(s * 5.)) * .10 + (1. - bil(s * 11.)) * .048 + (1. - bil(s * 24.)) * .02 - .085;
	d = max(d, -(p.y + .33 + (n3(s * 4.) - .5) * .06)); // base plate
	return clamp(-d * 34., 0., 1.);
}
float lightm(vec3 p, vec3 l) { float t = 0.; for (int i = 1; i <= 7; i++) t += dens(p + l * float(i) * .045); return exp(-t * .62); }
void fragment() {
	vec2 p = vec2(UV.x * 2. - 1., .5 - UV.y) ; p.x *= 1.; p.y *= 1.;
	vec3 acc = vec3(0.); float T = 1.;
	for (int i = 0; i < 56; i++) {
		vec3 q = vec3(p, -.62 + float(i) * .0215);
		float a = dens(q) * .5;
		if (a > .004) {
			vec3 c = vec3(lightm(q, normalize(vec3(.8, .5, -.45))), lightm(q, normalize(vec3(-.8, .5, -.45))), lightm(q, normalize(vec3(0., .8, .9))));
			acc += c * a * T; T *= 1. - a;
			if (T < .02) break;
		}
	}
	float al = 1. - T;
	COLOR = vec4(acc / max(al, .001), al);
}
