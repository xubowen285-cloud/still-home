shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D ageing : filter_linear_mipmap, repeat_enable;
float fleck(vec2 p){return fract(sin(dot(p,vec2(44.19,18.31)))*13231.4);}
void fragment(){
	vec2 v=UV*vec2(1.85,1.0);
	float r=min(distance(v,vec2(.43,1.12)),distance(v,vec2(1.26,1.16)));
	float rim=smoothstep(.81,.854,r);
	float dirt=texture(ageing,v*1.24).g;
	float streak=texture(ageing,vec2(r*4.,v.x*.1)).g;
	float film=smoothstep(.0,.24,1.-UV.y)*smoothstep(.38,.94,UV.y);
	vec2 cell=v*126.;vec2 id=floor(cell);float s=fleck(id);
	float dust=smoothstep(.961,1.,s)*(1.-smoothstep(.015,.162,length(fract(cell)-.5)));
	float top=1.-smoothstep(.0,.19,UV.y);
	ALBEDO=mix(vec3(.52,.51,.42),vec3(.04,.13,.14),top)+dust*.6;
	ALPHA=clamp(.016+film*.036+top*.42+rim*dirt*.151+.18*abs(streak-.6)*dirt+.49*dust,0.,.76);
}
