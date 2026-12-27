shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
float hash(vec2 p){
 vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
 h+=dot(h,h.yzx+33.33);
 return fract((h.x+h.y)*h.z);
}
float n2(vec2 p){
 vec2 k=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(k),hash(k+vec2(1,0)),f.x),mix(hash(k+vec2(0,1)),hash(k+vec2(1,1)),f.x),f.y);
}
void fragment(){
 float y=1.-UV.y;
 float t=TIME*3.7+dot(MODEL_MATRIX[3].xz,vec2(9.1,17.));
 float x=UV.x+(.16*y+.035)*sin(y*10.-t+3.2*n2(vec2(y*2.5,t*.33)));
 float w=(1.-.57*y);
 float core=(x-.5)/max(.1,w);
 float fuel=1.-smoothstep(.17,.49,abs(core));
 float turbulence=.60*n2(vec2(x*9.5,y*3.8-t))+.28*n2(vec2(x*17.5,y*6.7-t*1.24))+.12*n2(vec2(x*23.,y*9.-t*1.8));
 float tongue=(.31+.88*turbulence)*fuel-y;
 float body=smoothstep(-.11,.19,tongue)*smoothstep(.0,.075,y)*(1.-smoothstep(.87,1.,y));
 float intensity=smoothstep(.055,.65,tongue)*(.80+.20*turbulence);
 vec3 red=vec3(.76,.08,.008);
 vec3 orange=vec3(1.,.39,.034);
 vec3 yellow=vec3(1.,.91,.49);
 ALBEDO=mix(mix(red,orange,smoothstep(.0,.55,intensity)),yellow,smoothstep(.53,.98,intensity));
 ALPHA=body*(.69+.31*intensity);
}
