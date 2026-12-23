// All paint batches and scratches sample the same contact-space lattice.
// The compact 2D texture stores 5 depth slices for each of 3 contact sites.
uniform vec3 pivot;
uniform vec4 sites[3];
uniform vec4 pushes[3];
uniform vec3 cell_bounds[3];
uniform sampler2D cells:filter_linear, repeat_disable;
uniform float onset = 1.0;
uniform int count = 0;
varying vec3 body;

vec3 fold(vec3 p) {
 vec3 result = p;
 for (int i=0; i<3; i++) {
  if (i>=count) break;
  if (pushes[i].w<=0.0001) continue;
  vec3 d = p-sites[i].xyz;
  vec3 inward = vec3(pushes[i].x,0.0,pushes[i].z);
  vec3 tangent = vec3(inward.z,0.0,-inward.x);
  vec3 q = vec3(dot(d,tangent),d.y,max(0.0,dot(d,inward))) / cell_bounds[i];
  if(abs(q.x)>=1.0 || q.z>=1.0 || q.y>=2.0 || q.y<=-1.6) continue;
  float layer=q.z*4.0;
  vec2 uv=vec2(3.5+3.0*q.x,float(i)*20.0+floor(layer)*4.0+max(0.0,1.0+q.y)+0.5)/vec2(7.,60.);
  vec3 delta=mix(textureLod(cells,uv,0.0).xyz,textureLod(cells,uv+vec2(0.0,4.0/60.0),0.0).xyz,fract(layer));
  result += (tangent*delta.x+vec3(0.,delta.y,0.)+inward*delta.z)*smoothstep(-1.6,-1.0,q.y);
 }
 return result;
}
