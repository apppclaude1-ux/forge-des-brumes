shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
varying vec3 world_p;
void vertex(){world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec2 p){return fract(sin(dot(p,vec2(123.4,273.9)))*43758.5453);}
float noise(vec2 p){
 vec2 a=floor(p), b=fract(p);b=b*b*(3.-2.*b);
 return mix(mix(hash(a),hash(a+vec2(1.,0.)),b.x),mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.,1.)),b.x),b.y);
}
void fragment(){
 vec2 x=world_p.xz;
 float light=exp(-dot((x-vec2(-.8,-.25))*vec2(.15,.108),(x-vec2(-.8,-.25))*vec2(.15,.108)));
 float cloud=noise(x*.6)*.60+noise(x*1.7)*.29+noise(x*4.2)*.11;
 vec3 deep=vec3(.034,.225,.178), moss=vec3(.123,.62,.357);
 vec3 c=mix(deep,moss,clamp(light*.65+cloud*.48,0.,1.));
 float grit=(hash(floor(x*70.))-.5)*.021;
 ALBEDO=c+vec3(grit);
 EMISSION=ALBEDO*.48;
 ROUGHNESS=1.0;
}
void light(){
 // La moitié diffuse provient de la lampe directionnelle et donc de sa vraie carte d'ombre.
 // Le fond émis conserve les teintes même là où les rochers occultent la lampe.
 if(LIGHT_IS_DIRECTIONAL) {
   DIFFUSE_LIGHT += ALBEDO * ATTENUATION * max(dot(NORMAL,LIGHT),0.) * LIGHT_COLOR * .28;
 }
}
