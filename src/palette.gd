class_name Palette
## Les couleurs du ciel et de la lumière, heure par heure.
const KEYS := ["zenith", "mid", "horizon", "sun", "ambient", "lit", "dark"]
const T := [
	# heure, zénith, milieu, horizon, lumière, ambiance, nuage clair, nuage ombre, force soleil, force ambiance
	[0.0, "0c1538", "1d2c5c", "34497c", "9db4ff", "5a6cb0", "5a6da6", "26345f", .42, .62],
	[4.4, "141f4a", "38407a", "6d6496", "a9b4f0", "6470b0", "7b7aa8", "343d6e", .34, .64],
	[5.5, "3f62a4", "e39aa0", "ffc79a", "ffb27a", "a59cc8", "ffd3b8", "9a86b4", .85, .78],
	[7.0, "4d8fd6", "a5cfe8", "ffe9c6", "ffe2ae", "b9cbe6", "fff4e0", "a9bbdc", 1.15, .90],
	[11.0, "2f7ed8", "7cbcf0", "d3ecf6", "fff6de", "bdd6f2", "ffffff", "a3c0e6", 1.30, .95],
	[15.0, "3480d4", "86bdea", "e2edea", "fff0cc", "bccfec", "fffaf0", "a6bce0", 1.25, .93],
	[17.2, "4a7cc4", "e8bf9c", "ffd99a", "ffc879", "c0b4d4", "ffe6bc", "b296b8", 1.22, .86],
	[18.3, "4a5fa8", "ec8f86", "ffb468", "ff9f52", "b49ac8", "ffc48c", "9a72a6", 1.18, .82],
	[19.0, "35407f", "c0668a", "ff8f5e", "ff7f4c", "9486c0", "ff9f84", "6d5490", .80, .76],
	[19.8, "1f2a62", "65508e", "c87b86", "b49ae0", "6f74b8", "a67a9c", "40406f", .36, .70],
	[21.0, "101a44", "25346a", "44588c", "9db4ff", "5c6eb4", "6474aa", "2a3866", .42, .64],
	[24.0, "0c1538", "1d2c5c", "34497c", "9db4ff", "5a6cb0", "5a6da6", "26345f", .42, .62],
]
static func at(h: float) -> Dictionary:
	h = fposmod(h, 24.0)
	var i := 0
	while i < T.size() - 2 and T[i + 1][0] <= h: i += 1
	var a: Array = T[i]; var b: Array = T[i + 1]
	var k: float = smoothstep(0.0, 1.0, (h - a[0]) / (b[0] - a[0]))
	var o := {}
	for n in 7: o[KEYS[n]] = Color(a[n + 1]).lerp(Color(b[n + 1]), k)
	o.sun_e = lerpf(a[8], b[8], k); o.amb_e = lerpf(a[9], b[9], k)
	return o
