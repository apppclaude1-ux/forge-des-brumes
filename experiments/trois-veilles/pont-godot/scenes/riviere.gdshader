shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float veille:hint_range(0.0,1.0)=0.0;
varying vec3 wp;
void vertex() {
    wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    VERTEX.y+=sin(wp.z*2.7+TIME*1.38)*.018+sin(wp.x*3.1-wp.z*.9+TIME)*.013;
}
void fragment(){
    float z=-wp.z;
    float shore=-1.68+.46*sin(.36*z)+.15*cos(.57*z);
    float d=abs(wp.x-shore);
    float waterline=1.99+.09*sin(z*1.1+TIME*.83)+.025*sin(z*5.7-TIME*1.17);
    float tex=sin(z*16.0+sin(wp.x*5.1+TIME*.14)*1.8+TIME*1.42);
    float glint=smoothstep(.87,.995,tex)*smoothstep(.15,.83,sin(wp.x*4.4+sin(z*1.1+TIME*.25)*1.7));
    float foam=(1.0-smoothstep(.008,.113,abs(d-waterline)))*smoothstep(-.30,.23,sin(z*10.0+TIME*1.55));
    float island=(1.0-smoothstep(.13,1.27,d))*smoothstep(-.2,.9,sin(z*.54+TIME*.15));
    vec3 cyan=mix(vec3(.038,.157,.171),vec3(.034,.079,.153),veille);
    vec3 shorec=mix(vec3(.122,.265,.224),vec3(.085,.18,.22),veille);
    vec3 color=mix(cyan,shorec,smoothstep(.91,2.1,d));
    color+=mix(vec3(.12,.10,.043),vec3(.032,.050,.069),veille)*island;
    float bridge=1.0-smoothstep(.25,1.55,abs(wp.z-1.07-.15*sin(wp.x*5.0+TIME*1.1)));
    color*=1.0-.26*bridge;
    ALBEDO=mix(color,mix(vec3(.52,.63,.50),vec3(.272,.385,.454),veille),foam*.59+glint*.15);
    EMISSION=mix(vec3(.036,.054,.041),vec3(.030,.059,.089),veille)*glint*.39;
    ROUGHNESS=.72;
}
