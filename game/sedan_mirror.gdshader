shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D rear: source_color,filter_linear;
uniform float offset=0.;
void fragment(){
	vec2 v=abs(UV-.5);
	vec2 edge=max(v-vec2(.444,.373),vec2(0.0));
	if(length(edge*vec2(2.3,1.))>.123)discard;
	vec2 uv=vec2(1.-UV.x,UV.y);
	if (abs(offset)>.01)uv.x=uv.x*.48+.26+offset;
	vec3 view=texture(rear,uv).rgb;
	float rim=1.-smoothstep(.39,.516,max(v.x,v.y));
	ALBEDO=(view*vec3(.39,.49,.48)+vec3(.022,.034,.032))*(.31+.69*rim);
}
