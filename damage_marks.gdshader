shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
#include "res://crumple.gdshaderinc"
uniform vec4 transfer[3]; // colour of the other surface and scrape strength

float random_cell(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx)*vec3(0.1031,0.1030,0.0973));
 p += dot(p,p.yzx + 33.33);
 return fract((p.x + p.y)*p.z);
}
void vertex() {
 body = VERTEX+pivot;
 VERTEX = fold(body)-pivot + NORMAL*0.001;
}
void fragment() {
 vec3 rub = vec3(0.0);
 float smear = 0.0;
 float scrape = 0.0;
 vec2 uv = vec2(0.0);
 for (int i=0; i<3; i++) {
  if(i>=count) break;
  vec3 d=body-sites[i].xyz;
  vec2 n=pushes[i].xz;
  float recess=abs(dot(d.xz,n));
  float slide=transfer[i].w;
  float r=sites[i].w;
  float w=pushes[i].y;
  // Measure in metres. The side of a fender can share a projected
  // coordinate with the bumper but was never in contact with the post.
  vec2 q=vec2(dot(d.xz,vec2(n.y,-n.x)),d.y);
  vec2 patch_size=vec2(w>0.0?w+0.065:0.34*r,0.29*r);
  patch_size.x+=slide*0.48;
  float span=length(q/patch_size)+recess/(0.32+0.25*slide);
  float edge=1.0-smoothstep(0.22,1.25,span);
  float a=edge*min(1.0,0.27+pushes[i].w*3.4+slide);
  if(i==0) a*=onset;
  if(a>scrape){
   // Break up the marks around curved surfaces. A direct hit leaves
   // small chips. Only a sliding contact draws out paint transfer.
   uv=q+vec2(recess*0.66,recess*0.23);
   scrape=a;
   rub=transfer[i].rgb;
   smear=slide;
  }
 }
 if(scrape<0.01) discard;
 vec2 cut=vec2(uv.x,uv.y+uv.x*0.14);
 float grit=random_cell(floor(uv*96.0));
 float flake=random_cell(floor(cut*vec2(mix(39.0,9.0,smear),63.0)));
 float chip=smoothstep(0.86,1.12,flake*0.81+grit*0.48);
 // Parallel abrasion bands follow the contact tangent and taper across
 // the footprint. Fine paint removal reveals steel instead of flat black.
 float strand=cut.y*126.+sin(cut.x*21.)*.37;
 float line=abs(fract(strand)-.5);
 float aa=max(.045,fwidth(strand));
 float incision=(1.-smoothstep(.055,.055+aa,line))*(1.-smoothstep(.28,.75,aa));
 float carrier=random_cell(vec2(floor(strand),floor(cut.x*13.)));
 float hair=incision*smoothstep(.31,.82,carrier)*(.26+.74*smear);
 float exposed=max(chip,hair);
 float oxide=1.-smoothstep(.05,.5,abs(fract(strand*.19)-.5));
 ALBEDO=mix(mix(vec3(.11,.085,.064),rub,smear),mix(vec3(.36,.34,.31),vec3(.68,.66,.60),oxide*.5),exposed);
 ROUGHNESS=.82-exposed*.40;
 METALLIC=exposed*.67;
 ALPHA=scrape*clamp(.09+.19*grit+.67*exposed+.22*smear,0.,1.);
}
