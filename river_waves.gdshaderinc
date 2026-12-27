uniform float clock_s=0.;
 // A shared three-component Gerstner train. CPU wave_height in country.gd
 // inverts this same horizontal orbit for the canoe, swimmers and floats.
 uniform vec4 swell_a;
 uniform vec4 swell_b;
 uniform vec4 swell_c;
 uniform float chop;
 void gerstner(vec4 wave, vec2 p, inout vec3 displacement, inout vec2 slope){
  float phase=dot(wave.xy,p)-wave.z*clock_s;
  float height=wave.w*sin(phase);
  float shift=wave.w*cos(phase);
  displacement.y+=height;
  displacement.xz+=normalize(wave.xy)*(chop*shift);
  slope-=wave.xy*shift;
 }
 void swell(vec2 p, inout vec3 displacement, inout vec2 slope){
  gerstner(swell_a,p,displacement,slope);
  gerstner(swell_b,p,displacement,slope);
  gerstner(swell_c,p,displacement,slope);
 }
