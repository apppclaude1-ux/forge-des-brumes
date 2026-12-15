shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec3 world_p;
void vertex() {
    world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    VERTEX.y += sin(world_p.z * 1.8 + TIME * 1.3) * .028
        + cos(world_p.x * 2.4 - TIME * 1.5) * .017;
}
void fragment() {
    float z = -world_p.z;
    float shore = -3.4 + .55 * sin(.48 * z) + .33 * cos(.88 * z);
    float d = shore - world_p.x;
    float ripple = sin(z*10.0 + world_p.x*3.1 + sin(world_p.x*3.0)*1.1 + TIME*1.6);
    float foam = (1.0-smoothstep(.03,.20,abs(d-.3+.08*sin(z*3.0+TIME))))*.45;
    float glint = smoothstep(.89,.99,ripple)*smoothstep(.2,.8,sin(world_p.x*6.4 + z*1.2));
    vec3 color = mix(vec3(.066,.29,.34), vec3(.188,.54,.51), 1.0-smoothstep(.1,2.4,d));
    ALBEDO = mix(color,vec3(.69,.85,.77),foam+glint*.11);
    ROUGHNESS = .78;
}
