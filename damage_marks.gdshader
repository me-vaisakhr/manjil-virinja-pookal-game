shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;

uniform vec3 centre;
uniform float extent;
uniform float damage;
varying vec3 body;

float random_cell(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx)*vec3(0.1031,0.1030,0.0973));
 p += dot(p,p.yzx + 33.33);
 return fract((p.x + p.y)*p.z);
}
void vertex() {
 body=VERTEX;
 // Keep scuffs on the panel surface without changing the underlying model.
 VERTEX+=NORMAL*0.00085;
}
void fragment() {
 vec3 delta=(body-centre)/extent;
 float radius=length(delta*vec3(1.0,1.28,1.0));
 if (radius>1.0) discard;
 vec2 chip_uv=vec2(delta.x+delta.z*0.73,delta.y+delta.x*0.058);
 float grit=random_cell(floor(chip_uv*vec2(48.0,122.0)));
 float lines=random_cell(floor(vec2(chip_uv.x*4.0,chip_uv.y*98.0)));
 float edge=1.0-smoothstep(0.26,1.0,radius+grit*0.125);
 float metal=smoothstep(0.71,0.93,lines+grit*0.19);
 float scrape=edge*mix(0.44,1.0,damage);
 ALBEDO=mix(vec3(0.063,0.046,0.032)*grit,vec3(0.54,0.49,0.43),metal);
 ROUGHNESS=0.83-metal*0.37;
 METALLIC=metal*0.61;
 ALPHA=clamp(scrape*(0.6+lines*0.74),0.0,0.97);
}
