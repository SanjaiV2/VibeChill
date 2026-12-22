shader_type canvas_item;
render_mode blend_disabled, unshaded;
uniform float seed = 0.;
uniform float needle = 0.;
float h(float n) { return fract(sin(n * 127.1 + seed * 31.7) * 43758.5453); }
void fragment() {
	vec2 p = UV * 2. - 1.; vec4 o = vec4(.5, 0., 0., 0.);
	for (int i = 0; i < 90; i++) {
		float f = float(i); float r = sqrt(h(f)) * .74, a = h(f + 200.) * 6.283;
		vec2 c = vec2(cos(a), sin(a)) * r; float t = a + (h(f + 400.) - .5) * 1.7;
		vec2 q = p - c; q = vec2(q.x * cos(t) + q.y * sin(t), -q.x * sin(t) + q.y * cos(t));
		float L = mix(.17, .30, needle) * (.75 + .5 * h(f + 600.)), W = mix(.075, .040, needle) * (.8 + .4 * h(f + 700.));
		float k = clamp(q.x / L * .5 + .5, 0., 1.); float w = W * sin(3.1416 * pow(k, .8));
		float d = abs(q.y) - w; float m = step(abs(q.x), L) * (1. - smoothstep(-.006, .006, d));
		if (m > 0.) { o.r = mix(o.r, .25 + .75 * h(f + 900.), m); o.a = max(o.a, m); }
	}
	COLOR = o;
}
