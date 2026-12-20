// A pair of advected light fields. Pinches where neighbouring wave
// fronts converge move much faster than the broad bands of light.
uniform sampler2D silt : repeat_enable, filter_linear_mipmap;
uniform float clock_s=0.;
uniform float beam=1.;
float caustic(vec3 p){
 vec2 q=p.xz+vec2(.32,.19)*p.y;
 float t=clock_s;
 float a=texture(silt,q*.093+vec2(-.009,-.016)*t).r;
 float b=texture(silt,q*.117+vec2(.004,.012)*t+vec2(.21,.61)+a*.082).r;
 float line=1.-smoothstep(.0,.068,abs(a-b));
 return beam*(.39*line*line+.32*line)*smoothstep(.14,.61,a)*smoothstep(.0,.33,-p.y-.204);
}
