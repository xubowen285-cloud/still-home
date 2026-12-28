shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fabric : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scuff : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 pos;
varying vec3 norm;
void vertex(){pos=VERTEX; norm=NORMAL;}
void fragment(){
	vec3 n=abs(norm);
	vec2 uv=n.y>max(n.x,n.z)?pos.xz:(n.x>n.z?pos.zy:pos.xy);
	float k=COLOR.a;
	vec3 refl=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float ground=smoothstep(-.06,.1,refl.y);
	vec3 bounced=mix(vec3(.032,.025,.019),mix(vec3(.28,.316,.341),vec3(.123,.171,.218),refl.y),ground);
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	float age=texture(scuff,uv*1.9).g;
	if(k<0.2){
		float noise=texture(scuff,uv*7.0).g;
		ALBEDO=base*(0.56+0.4*age+noise*.52);
		ROUGHNESS=.45+.28*noise;
		NORMAL_MAP=texture(fabric,uv*4.0).xyz;
		NORMAL_MAP_DEPTH=.13;
	}else if(k<.4){
		vec3 nap=texture(fabric,uv*2.3).rgb;
		ALBEDO=base*(.46+.5*age+.62*nap.r);
		NORMAL_MAP=nap;NORMAL_MAP_DEPTH=.42;ROUGHNESS=.92;
	}else if(k<.6){
		ALBEDO=base*(.35+2.5*texture(grain,uv*vec2(1.3,4.)).rgb);
		ROUGHNESS=.23+.19*age;CLEARCOAT=.36;CLEARCOAT_ROUGHNESS=.32;
	}else if(k<.8){
		METALLIC=.56;ROUGHNESS=.14+.22*age;ALBEDO=base;
		EMISSION=bounced*(.038+.12*smoothstep(.0,.35,base.r))+.075*base;
	}else if(k<.95){ALBEDO=base;EMISSION=base*1.1;ROUGHNESS=.44;}
	else{
		float f=pow(1.0-abs(dot(NORMAL,VIEW)),3.0);
		ALBEDO=base*(.43+.32*age)+vec3(.08,.11,.12)*f;
		ROUGHNESS=.115+.13*age;METALLIC=.48;SPECULAR=.73;
		EMISSION=bounced*(.221+.46*f)*(.7+.48*age);
	}
}
