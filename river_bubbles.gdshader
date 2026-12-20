shader_type spatial;
render_mode unshaded, cull_back;
uniform float clock_s;
uniform float light;
varying float fade;
void vertex(){
 float t=clock_s;
 float phase=fract(COLOR.r+t*(.111+.094*COLOR.g));
 float up=clamp(phase*1.35,0.,1.);
 float depth=-.292-(MODEL_MATRIX*vec4(VERTEX,1.)).y;
 VERTEX+=vec3(.031*sin(6.34*t+COLOR.r*16.)*up,depth*up,.21*up+.037*sin(4.27*t+COLOR.g*9.));
 fade=smoothstep(.012,.18,up)*(1.-smoothstep(.88,1.,up));
}
void fragment(){
 float rim=1.-smoothstep(.05,.59,abs(dot(VIEW,NORMAL)));
 float glint=smoothstep(.72,.91,dot(NORMAL,normalize(vec3(-.49,.63,.64))));
 ALBEDO=mix(vec3(.49,.97,.93),vec3(1.),glint)*light;
 ALPHA=fade*(.09+.55*rim+.65*glint);
}
