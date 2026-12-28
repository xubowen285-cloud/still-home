shader_type spatial;
render_mode cull_disabled;

uniform sampler2D cloth_color : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, filter_linear_mipmap_anisotropic;
uniform float breeze = 0.0;
uniform float push = 0.0;
uniform float palm_z = 44.09;
uniform vec3 marks = vec3(0.0);
varying vec3 rest;

// The original hem is sewn to the line at the top. Bend the actual mesh,
// leaving the bamboo supports and the turned edge immobile.
void vertex() {
	rest = VERTEX;
	if (VERTEX.x > -41.29 && VERTEX.x < -40.96 && VERTEX.z > 43.46 &&
			VERTEX.z < 46.04 && VERTEX.y > .66 && VERTEX.y < 1.90) {
		float loose = smoothstep(0., .67, 1.90 - VERTEX.y);
		vec2 d = VERTEX.yz - vec2(1.425, palm_z);
		float weight = push * exp(-dot(d,d) * 28.0);
		float sway = (.020*sin(2.2*breeze+VERTEX.z*4.8+VERTEX.y)+.013*sin(3.6*breeze-VERTEX.y*3.)) * loose;
		VERTEX.x += sway + weight;
		NORMAL = normalize(NORMAL + vec3(0., d * weight * 56.0) * sign(NORMAL.x));
	}
}
float finger(vec2 p, vec2 a, vec2 b, float width) {
	vec2 v = b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.))-width;
}
float impression(vec2 p) {
	float dist = (length(p*vec2(1.,.80))-.046);
	dist = min(dist, finger(p,vec2(-.032,.017),vec2(-.054,.093),.009));
	dist = min(dist, finger(p,vec2(-.012,.022),vec2(-.021,.121),.011));
	dist = min(dist, finger(p,vec2(.009,.027),vec2(.012,.134),.011));
	dist = min(dist, finger(p,vec2(.030,.014),vec2(.052,.109),.010));
	dist = min(dist, finger(p,vec2(.029,-.019),vec2(.080,.033),.014));
	return 1.-smoothstep(-.006,.009,dist);
}
void fragment() {
	vec3 color = texture(cloth_color,UV).rgb * COLOR.rgb;
	vec3 normal = texture(detail,UV).rgb;
	float wet = 0.;
	if (rest.x > -41.29 && rest.x < -40.96 && rest.z > 43.49 &&
			rest.z < 44.71 && rest.y > 1.22 && rest.y < 1.71) {
		vec2 p = vec2(rest.z-44.09,rest.y-1.425);
		wet = marks.x * impression(p);
		if (marks.y > 0.) wet += marks.y * impression(mat2(vec2(.97,.24),vec2(-.24,.97))*vec2(.27-p.x,p.y-.051));
		if (marks.z > 0.) wet += marks.z * impression(mat2(vec2(.94,-.34),vec2(.34,.94))*(p+vec2(.27,.056)));
		wet = clamp(wet*(.45+.91*normal.g),0.,1.);
	}
	// Pale ash takes the weave of the quilt and catches the existing yard lamp.
	// Use reflected light so the imprints also darken in the folds.
	vec3 ash = vec3(.45,.41,.335) * (.69 + .55*normal.r);
	ALBEDO = mix(color,ash,wet*.76);
	ROUGHNESS = mix(.885,.62,wet);
	NORMAL_MAP = normal;
	NORMAL_MAP_DEPTH = .86;
}
