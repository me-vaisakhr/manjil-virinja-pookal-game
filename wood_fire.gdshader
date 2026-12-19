shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
float hash(vec2 p){
 vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
 h+=dot(h,h.yzx+33.33);
 return fract((h.x+h.y)*h.z);
}
float noise2(vec2 p){
 vec2 k=floor(p),f=fract(p);
 f=f*f*(3.0-2.0*f);
 return mix(mix(hash(k),hash(k+vec2(1,0)),f.x),
            mix(hash(k+vec2(0,1)),hash(k+vec2(1,1)),f.x),f.y);
}
void fragment(){
 float y=1.0-UV.y;
 float t=TIME*3.6+MODEL_MATRIX[3].z*17.0;
 float x=UV.x+.15*y*(noise2(vec2(y*2.8-t,t*.4))-.5);
 vec2 p=vec2(x*7.0,y*2.4-t);
 float n=.68*noise2(p)+.24*noise2(p*2.23)+.08*noise2(p*4.71);
 float fuel=1.0-smoothstep(.24,.49,abs(x-.5));
 float heat=(.12+1.06*n)*fuel-y;
 ALBEDO=mix(vec3(.88,.095,.01),vec3(1.,.59,.04),smoothstep(.02,.32,heat));
 ALBEDO=mix(ALBEDO,vec3(1.,.96,.68),smoothstep(.27,.64,heat));
 ALPHA=smoothstep(-.13,.105,heat)*smoothstep(0.,.06,y)*(1.-smoothstep(.84,1.,y))*fuel;
}
