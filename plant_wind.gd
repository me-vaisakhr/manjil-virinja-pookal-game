extends RefCounted

# Smooth, advected value noise. One 4 KiB tile for the whole village,
# uploaded once. Each vertex needs one filtered lookup. The three channels
# vary pressure, crosswind and the timing of smaller turbulent eddies.
static func tile():
 var rng=RandomNumberGenerator.new()
 rng.seed=19840703
 var image=Image.create(32,32,false,Image.FORMAT_RGBA8)
 for y in 32:
  for x in 32:
   image.set_pixel(x,y,Color(rng.randf(),rng.randf(),rng.randf(),1.))
 return ImageTexture.create_from_image(image)

# Integrate the prevailing eastward flow with a lateral meander. Keeping
# displacement independent of rain prevents teleports as a shower begins.
static func travel(seconds:float)->Vector2:
 return Vector2(4.2*seconds,.97*seconds-5.2*cos(.29*seconds)-.54*cos(.94*seconds))

const FIELD="""
uniform sampler2D gust_tile : filter_linear, repeat_enable;
uniform vec2 breeze = vec2(.35,.1);
uniform vec2 travel = vec2(0.);
vec3 plant_wind(vec2 rest_xz) {
 vec2 q=(rest_xz-travel)*vec2(.27,.16);
 vec2 f=fract(q);
 vec2 uv=(floor(q)+f*f*(3.-2.*f)+.5)/32.;
 vec3 gust=textureLod(gust_tile,uv,0.).rgb;
 vec2 side=vec2(-breeze.y,breeze.x);
 vec2 wind=breeze*(.36+1.15*gust.r)+side*((gust.g-.5)*.62);
 return vec3(wind,6.283185*gust.b);
}
"""

# Instanced rice and ixora use local y, verges carry height above the slope
# in the alpha byte. Keep the blade length approximately constant as it leans.
const CROPS="""
void vertex(){
 mat3 basis=mat3(MODEL_MATRIX);
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float h=COLOR.a<.5 ? COLOR.a*2.5 : max(0.,VERTEX.y);
 float lever=min(h,1.34);
 vec3 wind=plant_wind(world.xz);
 float phase=dot(world.xz,vec2(-1.2,-.38))+clock_s*4.45+wind.z;
 float wave=.88+.26*sin(phase)+.13*sin(phase*1.77+world.z*3.3);
 vec2 offset=wind.xy*(.38*lever*lever*wave);
 vec3 motion=vec3(offset.x,-.5*dot(offset,offset)/max(.05,lever),offset.y);
 // The model includes yaw and non-uniform growth scales. Transform the
 // world displacement back once, without multiplying by scale twice.
 vec3 scale2=vec3(dot(basis[0],basis[0]),dot(basis[1],basis[1]),dot(basis[2],basis[2]));
 VERTEX+=(transpose(basis)*motion)/max(scale2,vec3(.0001));
 vec3 n=basis*NORMAL;
 NORMAL=transpose(basis)*normalize(n+vec3(offset.x,0.,offset.y)*n.y);
 base_n=normalize(basis*NORMAL);
}
"""

# Tree UV.x packs an integer family and half the distance along the stem.
# Separate free-edge weights ensure that both sides of a midrib always meet.
# All offsets are evaluated from the undeformed mesh, even in shadow passes.
const TREES="""
void bend_plant(inout vec3 p, inout vec3 n, vec2 weights, vec2 local_axis,
                mat3 basis, vec2 origin, float clock_s) {
 float family=floor(weights.x);
 if(family<.5){return;}
 float progress=fract(weights.x)*2.;
 float tip=weights.y;
 bool palm=family<2.5;
 bool plantain=family==3. || family==6.;
 vec2 axis=(basis*vec3(local_axis.x,0.,local_axis.y)).xz;
 // Every palm part inherits the same movement at the crown. A garden
 // mesh contains many plantains, so sample near each leaf's own petiole.
 vec2 at=palm ? origin : (plantain ? p.xz-axis*progress*1.82 : p.xz);
 vec3 field=plant_wind(at);
 vec2 wind=field.xy;
 float speed=length(wind);
 float phase=clock_s*2.35+field.z+dot(at,vec2(.49,-.26));
 float flex=progress*progress;
 if(palm){
  float height=family==1. ? flex : 1.;
  vec2 sway=wind*(height*(.50+.13*sin(phase*.62)));
  p.xz+=sway;
  p.y-=.047*dot(sway,sway);
  if(family==1.){return;}
 }
 float beat=sin(phase*1.76-2.3*progress+axis.x*2.6-axis.y*1.3);
 float flutter=sin(dot(p,vec3(2.43,1.19,-1.62))-clock_s*8.65+field.z);
 if(palm || plantain){
  // A slower bend along the rib, a delayed twist across its margins,
  // then the independent higher-frequency motion of each free leaflet.
  float pressure=dot(axis,wind);
  vec2 across=wind-axis*pressure;
  float span=palm ? .61 : .34;
  float arc=flex*span;
  float free=tip*speed*(palm ? .142 : .079);
  vec2 swing=arc*(across+wind*.28)*(1.+.22*beat);
  float lift=arc*(pressure*.53+speed*(.31*beat-.18));
  p.xz+=swing+wind*(tip*.083*(.48+flutter));
  float wave=lift+free*flutter;
  // Keep the low, clamped leaves in the parking bay above the bikes.
  p.y+=family==6. ? max(-.025,wave) : wave;
  n=normalize(n+vec3(-swing.x,free*flutter,-swing.y)*.34);
 }else{
  // Broadleaf boughs use a low-frequency swing. Ferns and shrubs
  // flex above their root and follow smaller eddies near the ground.
  float strength=family==4. ? .215 : .146;
  vec2 sway=wind*strength*progress*(.93+.26*beat+.2*tip*flutter);
  p.xz+=sway;
  p.y+=speed*progress*(.039*beat+.04*tip*flutter)-.4*dot(sway,sway);
  n=normalize(n+vec3(sway.x,.12*speed*tip*flutter,sway.y)*.45);
 }
}
"""
