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
 float chip=smoothstep(0.9,1.15,flake*0.81+grit*0.48);
 ALBEDO=mix(mix(vec3(0.13,0.115,0.096),rub,smear),vec3(0.46,0.43,0.38),chip);
 ROUGHNESS=0.77-chip*0.31;
 METALLIC=chip*0.57;
 ALPHA=scrape*(0.12+0.23*grit+0.55*chip+0.12*smear);
}
