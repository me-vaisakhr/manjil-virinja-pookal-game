// Local waves are stored as signed metres relative to the Gerstner surface.
// Texture edges absorb outgoing energy. Never wrap it to the opposite bank.
uniform sampler2D reactive_map : filter_linear,repeat_disable;
uniform vec4 reactive_rect=vec4(0.);
uniform vec4 trail_a[12];
uniform vec4 trail_b[12];
uniform vec4 froth[12];
uniform int trail_a_count=0;
uniform int trail_b_count=0;
uniform int froth_count=0;
uniform float wake=0.;
uniform float ferry_power=0.;

float patch_height(vec2 p){
 return textureLod(reactive_map,p,0.).r;
}
bool in_patch(vec2 p){
 return reactive_rect.z>0. && max(abs(p.x-.5),abs(p.y-.5))<.5;
}
vec2 ripple_slope(vec2 p){
 vec2 h=vec2(reactive_rect.w,0.);
 vec2 tilt=vec2(patch_height(p-h)-patch_height(p+h),patch_height(p-h.yx)-patch_height(p+h.yx));
 return tilt*(.65*reactive_rect.z/max(.0001,reactive_rect.w));
}

// A narrow leading wave cuts the surface at the waterline. The trailing
// crests below are independent of the instantaneous heading and speed.
float pressure(vec2 p,vec4 hull,float drive,inout vec2 slope){
 vec2 d=p-hull.xy;
 vec2 normal=vec2(-hull.w,hull.z);
 float along=dot(d,hull.zw);
 float side=dot(d,normal);
 float width=.51-.057*along*along;
 float edge=abs(side)-width-.06;
 float strength=drive*(1.-smoothstep(1.94,2.81,abs(along)));
 float curl=1.-smoothstep(.03,.23,abs(edge));
 slope+=normal*sign(side)*clamp(edge*12.,-1.,1.)*(.24*curl*strength);
 return curl*strength*(.14+.65*smoothstep(.54,2.32,abs(along)));
}

// Closest point on the advected bow path. XY of each sample comes from
// the live hull, ZW store age and speed at emission. Each packet spreads
// laterally while the water carries it downstream, even after braking.
float trail(vec2 p, bool ferry, int count, float rough, inout vec2 slope){
 vec4 a=ferry?trail_b[0]:trail_a[0];
 if(dot(p-a.xy,p-a.xy)>361.)return 0.;
 float closest=36.;
 vec2 offset=vec2(0.);
 float age=0.;
 float speed=0.;
 float end_fade=0.;
 for(int i=1;i<12;i++){
  if(i>=count)break;
  vec4 b=ferry?trail_b[i]:trail_a[i];
  vec2 v=b.xy-a.xy;
  float frac=clamp(dot(p-a.xy,v)/max(dot(v,v),.00001),0.,1.);
  vec4 q=mix(a,b,frac);
  vec2 diff=p-q.xy;
  float dist=dot(diff,diff);
  if(dist<closest){
   closest=dist;
   offset=diff;
   speed=q.w;
   age=q.z;
   // Fade short end caps to avoid attaching a circle to a stopped bow.
   end_fade=1.-smoothstep(.03,.53,abs(dot(v,diff))*inversesqrt(max(.0001,dot(v,v))));
  }
  a=b;
 }
 if(closest>=36.)return 0.;
 float width=sqrt(closest);
 float lift=smoothstep(.25,3.1,speed)*end_fade*(1.-smoothstep(.36,3.1,age));
 float rim=.26+age*(.58+.104*speed);
 float s=width-rim+rough*(.16+.053*age);
 float crest=1.-smoothstep(.025,.24+.072*age,abs(s));
 float echo=1.-smoothstep(.02,.21+.07*age,abs(s+.48));
 float centre=(1.-smoothstep(.08,.48+age*.19,width))*smoothstep(2.9,5.,age*speed);
 vec2 axis=offset*inversesqrt(max(.001,closest));
 slope+=axis*lift*(.25*crest*clamp(s*8.,-1.,1.)+.14*echo*clamp((s+.48)*9.,-1.,1.));
 return lift*(.62*crest+.34*echo+.58*centre);
}

float bubbles(vec2 p,float rough,inout vec2 slope){
 float white=0.;
 for(int i=0;i<12;i++){
  if(i>=froth_count)break;
  vec4 q=froth[i];
  vec2 d=p-q.xy;
  float radius2=dot(d,d);
  if(radius2>14.)continue;
  float size=sqrt(q.w);
  float age=q.z;
  float fade=1.-smoothstep(.08,1.15+1.6*q.w,age);
  float radius=sqrt(radius2)+rough*.18*size;
  float spread=(.27+age*.91)*size;
  float s=radius-spread;
  float rim=1.-smoothstep(.0,.235*size,abs(s));
  float air=1.-smoothstep(.01,spread+.17*size,radius);
  float energy=fade*size;
  slope+=d*inversesqrt(max(.001,radius2))*(.15*rim*energy*clamp(10.*s,-1.,1.));
  white+=energy*(.88*rim+air*(1.-smoothstep(.07,.7+q.w,age)));
 }
 return min(1.2,white);
}
