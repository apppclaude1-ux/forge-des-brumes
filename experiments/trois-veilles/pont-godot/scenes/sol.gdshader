shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float veille:hint_range(0.0,1.0)=0.0;
varying vec3 wp;
float grain(vec2 p){
    vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
    vec4 k=vec4(i.x+i.y*41.7,i.x+1.0+i.y*41.7,i.x+(i.y+1.0)*41.7,i.x+1.0+(i.y+1.0)*41.7);
    vec4 g=fract(sin(k*13.127+5.23)*43758.54);
    return mix(mix(g.x,g.y,f.x),mix(g.z,g.w,f.x),f.y);
}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
    vec2 p=wp.xz;
    float shore=-1.68+.46*sin(-.36*p.y)+.15*cos(.57*p.y);
    float d=abs(p.x-shore);
    float rough=grain(p*1.25);
    float fine=grain(p*5.7);
    vec3 grass=mix(vec3(.228,.272,.146),vec3(.35,.34,.193),rough);
    vec3 shale=mix(vec3(.254,.221,.192),vec3(.34,.296,.227),rough);
    vec3 bank=mix(vec3(.221,.219,.172),vec3(.351,.311,.237),rough);
    float exposed=smoothstep(.57,2.1,wp.y+rough*.30);
    vec3 color=mix(grass,shale,exposed);
    color=mix(color,bank,(1.0-smoothstep(1.81,2.90,d+.12*rough))*.89);
    float road_z=1.07-max(0.0,p.x-1.11)*.72+.1*sin(p.x*1.6);
    float road=(1.0-smoothstep(.46,.93,abs(p.y-road_z)+(.23*rough)))*smoothstep(1.9,2.4,d);
    road*=1.0-smoothstep(2.7,3.8,abs(p.x-1.4));
    color=mix(color,vec3(.408,.347,.244),road*.88);
    color*=.927+fine*.143;
    color=mix(color,color*vec3(.83,.96,1.15),veille*.77);
    ALBEDO=color;
    ROUGHNESS=.96;
}
