shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D base_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D packed_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool paving=false;
uniform bool street=false;
uniform bool planks=false;
uniform float lamp=1.;
varying vec3 world;
varying vec3 axis;
float hash(vec2 p) {
    vec3 h=fract(p.xyx*vec3(.1031,.103,.0973));
    h+=dot(h,h.yzx+33.33);
    return fract((h.x+h.y)*h.z);
}
float n(vec2 p){
    vec2 i=floor(p), t=fract(p);
    t=t*t*(3.-2.*t);
    return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),t.x),t.y);
}
float age(vec2 p){
    return .51*n(p)+.28*n(p*3.3+12.4)+.14*n(p*11.1)+.07*n(p*35.7+4.);
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;axis=MODEL_NORMAL_MATRIX*NORMAL;}
// A reflection lobe follows the viewer across uneven slabs. Sources are the
// actual porch bulb, doorway and lane light, limited to their own courtyards.
float pool(vec3 ray,vec3 origin,float w,float h){
    vec3 l=origin-world;
    vec2 f=normalize(l.xz+vec2(.0001));
    vec2 a=vec2(dot(ray.xz,vec2(f.y,-f.x)),ray.y-normalize(l).y);
    vec2 u=a/vec2(w,h);
    return smoothstep(.01,.4,dot(ray.xz,f))*pow(1.+dot(u,u),-1.65);
}
void fragment(){
    vec3 col=texture(base_map,UV).rgb;
    vec3 normal=texture(bumps,UV).rgb;
    vec3 orm=texture(packed_map,UV).rgb;
    vec3 refl=vec3(0.);
    float damp=0.;
    if(paving && axis.y>.8){
        vec2 p=world.xz;
        float coarse=age(p*vec2(1.35,1.95)+4.);
        float grit=n(p*62.);
        float low=coarse*.78+.12*grit+.1*(1.-orm.g);
        damp=smoothstep(.32,.57,low);
        float wet=smoothstep(.456,.536,low+.045*normal.y);
        vec3 cam=normalize(CAMERA_POSITION_WORLD-world);
        vec3 ripple=normalize(vec3((normal.r-.5)*.38+.08*(grit-.5),1.,(normal.g-.5)*.34+.053*(n(p*41.)-.5)));
        vec3 ray=reflect(-cam,ripple);
        float grazing=pow(1.-max(0.,cam.y),2.1);
        float sky=smoothstep(.1,.65,ray.y);
        refl=vec3(.028,.062,.074)*(.18+.82*sky);
        if(!street){
            float bulb=pool(ray,vec3(0.,2.53,.62),.042,.22);
            float glow=pool(ray,vec3(0.,2.53,.62),.19,.28);
            float door=pool(ray,vec3(-2.1,1.32,3.23),.18,.29);
            refl+=vec3(1.,.49,.183)*lamp*(bulb*.45+glow*.087);
            refl+=vec3(.177,.064,.021)*door;
        }else{
            refl+=vec3(.36,.188,.057)*pool(ray,vec3(-3.82,3.96,9.72),.095,.28);
        }
        refl*=(.06*damp+.94*wet)*(.45+grazing)*(.49+.92*grit);
        col*=mix(vec3(.94),vec3(.35,.42,.42),damp);
        ROUGHNESS=mix(clamp(orm.g,.56,.96),.17+.12*grit,wet);
        NORMAL_MAP_DEPTH=mix(.88,.22,wet);
        SPECULAR=.42+.17*damp;
    }else{
        vec2 p=vec2(world.x+world.z,world.y);
        float mildew=age(p*vec2(3.9,2.)+12.);
        float streak=age(p*vec2(17.,1.1));
        float rim=1.-smoothstep(.08,.65,world.y-.45*(mildew-.43)-.31*(streak-.55));
        float stain=smoothstep(.48,.72,.7*mildew+.3*streak);
        col*=mix(vec3(1.03),vec3(.22,.32,.25),clamp(rim*.84+stain*.49,0.,1.));
        if (planks){
            col*=vec3(.94,.92,.86);
            ROUGHNESS=clamp(.22+.32*orm.g+.3*(streak-.5)+.22*rim,.22,.86);
        }else{
            col=mix(col,vec3(dot(col,vec3(.24,.66,.10))),.20);
            ROUGHNESS=clamp(orm.g*.87-.13*rim,.38,.96);
        }
        NORMAL_MAP_DEPTH=.96;
    }
    ALBEDO=col;
    EMISSION=refl;
    NORMAL_MAP=normal;
    AO=orm.r;
}
