shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D lane : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
// Warped, overlapping scales keep the clay band from repeating at junctions.
float hash21(vec2 p){vec3 p3=fract(p.xyx*vec3(.1031,.11369,.13787));p3+=dot(p3,p3.yzx+19.19);return fract((p3.x+p3.y)*p3.z);}
float value_noise(vec2 p){
 vec2 f=fract(p);p=floor(p);f=f*f*(3.-2.*f);
 return mix(mix(hash21(p),hash21(p+vec2(1.,0.)),f.x),mix(hash21(p+vec2(0.,1.)),hash21(p+vec2(1.)),f.x),f.y);
}
void fragment(){
 vec2 p=w.xz;
 mat2 turn=mat2(vec2(.8,.6),vec2(-.6,.8));
 float macro=value_noise(p*.52);
 float stones=value_noise(turn*p*4.6);
 vec2 grain_uv=(turn*p)*1.36;
 vec3 small=texture(dirt_n,grain_uv).rgb;
 float speck=small.g-.5;
 float cross_dist=min(abs(p.y-30.5),abs(p.y-48.5));
 float x=p.x-.125*sin(p.y*.57)-.19*sin(p.y*.215);
 float y=p.y-(p.y<39.5?30.5:48.5)-.11*sin(p.x*.65);
 float border=min(abs(p.x)-1.57,cross_dist-1.03);
 float edge=smoothstep(-.38,.41,border+.91*(macro-.5)+.48*(stones-.5)+.55*speck);
 float wear=abs(abs(x)-.73);
 float rut=(1.-smoothstep(.078,.235,wear+.13*speck+.056*stones))*(.6+.4*macro);
 rut=max(rut,.56*(1.-smoothstep(.065,.18,abs(abs(y)-.65)+.23*speck)));
 float track=(1.-smoothstep(.014,.037,abs(fract((p.y+.55*abs(x)*sign(x))*7.4)-.5)*.128))*rut*(1.-smoothstep(.8,4.,length(fwidth(p))*140.));
 vec3 dirt=texture(earth,p*.47).rgb;
 vec3 clay=mix(texture(lane,p*.31).rgb,texture(lane,turn*p*.53).rgb,macro*.65);
 vec3 exposed=texture(concrete,grain_uv*.63).rgb;
 vec3 n=texture(grit,p*.31).rgb;
 float wetness=.57*value_noise(p*vec2(1.7,.67)+32.)+.29*macro+.14*stones+.093*speck+.18*rut;
 float damp=smoothstep(.43,.74,wetness);
 float pool=smoothstep(.737,.769,wetness)*(1.-edge);
 float sand=smoothstep(.42,.84,stones-.24*macro+.5*speck);
 vec3 dry=mix(clay,exposed*vec3(.86,.74,.59),sand*.56);
 vec3 base=mix(dry*(.95-.17*rut-.12*track-.28*damp),dirt,edge);
 ALBEDO=mix(base*(.86+.26*macro+.26*speck),base*vec3(.55,.60,.64),pool);
 float sky=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),2.);
 EMISSION=vec3(.036,.055,.062)*sky*pool;
 ROUGHNESS=mix(mix(.91,.48,damp*(1.-edge)),.085,pool);
 NORMAL_MAP=vec3(clamp(n.xy+(small.xy-.5)*.72,vec2(.0),vec2(1.)),n.z);
 NORMAL_MAP_DEPTH=mix(.85,.016,pool);SPECULAR=mix(.34,.57,pool);
}
