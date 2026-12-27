shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 trace;
void vertex(){trace=COLOR;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void fragment(){
 float x=abs(UV.x-.5)*2.;
 float edge=1.-smoothstep(.57,1.,x);
 float ends=smoothstep(0.,.12,UV.y)*(1.-smoothstep(.88,1.,UV.y));
 float grain=hash(floor(UV*vec2(25.,105.)));
 float tread=.8+.2*sin(UV.y*60.+UV.x*7.);
 ALBEDO=trace.rgb*(.75+.24*grain);
 ROUGHNESS=.94;
 ALPHA=trace.a*edge*ends*tread*(.54+.46*grain);
}
