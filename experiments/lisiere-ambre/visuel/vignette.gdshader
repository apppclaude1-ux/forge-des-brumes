shader_type canvas_item;
void fragment(){
 vec2 p=abs(UV-vec2(.50,.45));
 float a=.34*smoothstep(.32,.68,length(p*vec2(1.1,1.06)))+.12*smoothstep(.20,.52,p.y);
 COLOR=vec4(.028,.075,.15,a);
}
