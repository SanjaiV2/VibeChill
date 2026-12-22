// Lumière en aplats : une limite nette entre clair et ombre, adoucie d'un rien.
void light() {
	float n = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(.02, .10, n) * smoothstep(.25, .7, ATTENUATION);
		float hi = smoothstep(.62, .70, n) * lit;
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * (lit * .86 + hi * .14);
	} else {
		float w = ATTENUATION * (n * .5 + .5);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * (w * .5 + smoothstep(.08, .16, w) * .16 + smoothstep(.3, .4, w) * .2);
	}
}
