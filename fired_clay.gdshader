shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){
 local=VERTEX;
}
float grit(vec3 p){
 p=fract(p*.1031);
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
void fragment(){
 vec3 p=local;
 float grain=grit(floor(p*480.0))-.5;
 float ridge=sin(p.y*560.+sin(p.x*32.)+cos(p.z*44.));
 float stain=sin(p.x*37.+p.y*16.)*sin(p.z*25.-p.y*31.);
 vec3 clay=COLOR.rgb*(1.+grain*.21+ridge*.027+stain*.067);
 float soot=1.-smoothstep(.055,.16,length(p-vec3(0.,.21,.236)));
 ALBEDO=clay*(1.-.48*soot);
 ROUGHNESS=.92;
 float glow=1.-smoothstep(.06,.225,length(p-vec3(0.,.117,.225)));
 EMISSION=vec3(.42,.085,.009)*glow*glow*(.92+.08*sin(TIME*12.7));
}
