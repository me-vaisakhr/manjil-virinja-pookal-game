extends RefCounted

# Keep rain outdoors, including when viewed through a window. The mask uses
# the vehicle art transform (suspension, slope, roll and the coach offset),
# never the position or orientation of the player or camera.
const MAX_ROOFS=24
# Half width, low Z, high Z and top, measured in fleet artwork coordinates.
const CABIN={
 "taxi":Vector4(.82,-1.27,1.08,1.15),
 "saloon":Vector4(.78,-1.21,1.03,1.10),
 "auto":Vector4(.65,-1.16,1.,1.27),
 "pinkauto":Vector4(.68,-1.19,1.,1.24),
 "matador":Vector4(.96,-2.21,2.12,1.61),
 "lorry":Vector4(1.03,.32,2.18,2.13),
 "classic":Vector4(1.03,.32,2.18,2.13),
 "goods":Vector4(1.03,.32,2.18,2.13),
 "bus":Vector4(1.22,-5.05,3.49,3.01),
 "privatebus":Vector4(1.23,-5.25,3.55,2.94),
 "jeep":Vector4(.80,-1.58,.78,1.41)}
const SHADER="""shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
uniform float light=1.;
uniform int roof_count = 0;
uniform vec4 planes[72];
varying vec3 spot;
varying float glint;
void vertex() {
 // Keep the quad aligned with the falling axis. Widen a distant streak
 // to a pixel footprint and reduce opacity by the same area ratio.
 vec3 centre=MODEL_MATRIX[3].xyz;
 vec3 fall=MODEL_MATRIX[1].xyz;
 vec3 side=cross(fall,CAMERA_POSITION_WORLD-centre);
 side*=inversesqrt(max(.000001,dot(side,side)));
 float range_m=length(CAMERA_POSITION_WORLD-centre);
 float seed=fract(float(INSTANCE_ID)*.61803399);
 float w=.006+.006*seed;
 float footprint=max(w,2.65*range_m/(VIEWPORT_SIZE.y*PROJECTION_MATRIX[1].y));
 glint=(.29+.27*seed)*(w/footprint)*smoothstep(.32,1.38,range_m);
 spot=centre+fall*(.5-UV.y)*(.116+.162*seed)+side*(UV.x-.5)*footprint;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(spot,1.);
}
void fragment() {
 vec4 p=vec4(spot,1.0);
 for(int i=0;i<24;i++) {
  if(i>=roof_count) break;
  int k=i*3;
  if(abs(dot(planes[k],p))<=1.0 &&
     abs(dot(planes[k+1],p))<=1.0 &&
     abs(dot(planes[k+2],p))<=1.0) discard;
 }
 float edge=1.-smoothstep(.18,.5,abs(UV.x-.5));
 float tail=smoothstep(0.,.15,UV.y)*(1.-smoothstep(.24,1.,UV.y));
 ALBEDO=vec3(.83,.90,1.)*light;
 ALPHA=glint*edge*tail;
}
"""
var material=ShaderMaterial.new()
var planes=PackedVector4Array()
var count=0
var residual=0.
var included={}

func _init():
 planes.resize(3*MAX_ROOFS)
 material.shader=Shader.new()
 material.shader.code=SHADER

func add_box(frame:Transform3D,center:Vector3,half_size:Vector3):
 if count>=MAX_ROOFS:return
 var inverse=frame.affine_inverse()
 var rows=inverse.basis.transposed()
 for i in 3:
  var axis=rows[i]/half_size[i]
  planes[count*3+i]=Vector4(axis.x,axis.y,axis.z,(inverse.origin[i]-center[i])/half_size[i])
 count+=1

func vehicle(art,observer):
 if not is_instance_valid(art) or not art.is_visible_in_tree() or included.has(art):return
 if art.global_position.distance_squared_to(observer)>28.*28.:return
 var kind=art.get_meta(&"fleet_key","")
 if not CABIN.has(kind):return
 included[art]=true
 var bounds=CABIN[kind]
 var low=-.52
 var center=Vector3(0.,(bounds.w+low)*.5,(bounds.z+bounds.y)*.5)
 var half_size=Vector3(bounds.x,(bounds.w-low)*.5,(bounds.z-bounds.y)*.5)
 add_box(art.global_transform,center,half_size)

# The festival buildings are built outside g.rooms. Use roof footprints
# in site coordinates so the open courtyard and the steps still get rain.
func courtyard_roofs(g,observer):
 for i in g.feast.sites.size():
  var site=g.feast.sites[i]
  if site.global_position.distance_squared_to(observer)>56.*56.:continue
  var frame=site.global_transform
  if site.global_position.distance_squared_to(observer)<33.*33.:
   match i%3:
    0:
     # Nave and the higher centre under the ridge.
     add_box(frame,Vector3(0,2.5,-1.35),Vector3(6.38,2.75,6.56))
     add_box(frame,Vector3(0,6.,-1.42),Vector3(3.25,.79,6.49))
    1:
     # Mandapam, inner shrine and two separate lamp galleries.
     add_box(frame,Vector3(0,1.52,2.391),Vector3(3.1,1.765,2.61))
     add_box(frame,Vector3(0,1.32,-3.32),Vector3(3.25,1.55,3.25))
     for side in [-1,1]:
      add_box(frame,Vector3(side*4.739,1.2,2.846),Vector3(2.174,1.45,1.))
    2:
     add_box(frame,Vector3(0,1.81,-.362),Vector3(6.834,2.056,6.175))
  for house in g.holy_sites.plots[i].homes:
   var origin=Vector3(house.at.x,0.,house.at.y)
   if (frame*origin).distance_squared_to(observer)>30.*30.:continue
   var home=frame*Transform3D(Basis(Vector3.UP,house.turn),origin)
   add_box(home,Vector3(0,1.35,0),Vector3(4.52,1.60,3.74))

func collect(g):
 count=0
 included.clear()
 var observer=g.actor.global_position
 if "village_dog" in g and "daily" in g.village_dog and observer.distance_squared_to(g.village_dog.daily.den)<900.:g.village_dog.daily.roof(self)
 # Prioritize the occupied cabin, including boarding and loan handovers.
 if g.loan.art:vehicle(g.loan.art,observer)
 if g.mode=="ride" and g.ride:vehicle(g.ride.art,observer)
 vehicle(g.bus_art,observer)
 vehicle(g.jeep_art,observer)
 if g.get("incidents") and g.incidents.station.art:
  vehicle(g.incidents.station.art,observer)
  var roof=g.incidents.station.entry+Vector3(0.,1.6,3.1)
  if observer.distance_squared_to(roof)<900.:add_box(Transform3D.IDENTITY,roof,Vector3(4.55,1.72,3.78))
 var ward=Vector3(-74.,1.5,-21.)
 if observer.distance_squared_to(ward)<900.:add_box(Transform3D.IDENTITY,ward,Vector3(3.55,1.69,3.08))
 courtyard_roofs(g,observer)
 if g.get("events"):g.events.site.add_roofs(self)
 # The connected classrooms and their open veranda share a single tiled roof.
 var school=Vector3(-30.,2.,-48.65)
 if observer.distance_squared_to(school)<1600.:
  add_box(Transform3D.IDENTITY,school,Vector3(20.4,1.95,4.95))
  add_box(Transform3D.IDENTITY,Vector3(-40.5,2.,-34.4),Vector3(8.8,1.95,4.))
 for house in g.households.near:
  add_box(house.frame,Vector3(0,1.48,0),Vector3(4.86,1.76,4.))
 var home=Vector3(-11.65,1.45,23.)
 if observer.distance_squared_to(home)<900.:add_box(Transform3D.IDENTITY,home,Vector3(4.58,1.73,4.83))
 for room in g.rooms:
  if room.center.distance_squared_to(observer)>900.:continue
  add_box(Transform3D(room.rot,room.center),Vector3(0.,1.45,0.),Vector3(4.77,1.72,3.87))
 for car in g.traffic:
  vehicle(car.art,observer)
  if count>=MAX_ROOFS:break
 material.set_shader_parameter("roof_count",count)
 if count:material.set_shader_parameter("planes",planes)


# Follow the world-space vertical ray from a candidate ground hit back
# through the same boxes as the streak shader. A ground point UNDER a
# raised cabin need not be INSIDE it. Clip the ray against all three
# local slabs, including the y components of pitched vehicle axes.
func covered_below(p:Vector3)->bool:
 var point:=Vector4(p.x,p.y,p.z,1.)
 for i in count:
  var low:=0.
  var high:=INF
  for j in 3:
   var plane:Vector4=planes[3*i+j]
   var d:=plane.dot(point)
   if absf(plane.y)<.000001:
    if absf(d)>1.:
     high=-1.
     break
   else:
    var a:=(-1.-d)/plane.y
    var b:=(1.-d)/plane.y
    low=maxf(low,minf(a,b))
    high=minf(high,maxf(a,b))
    if high<low:break
  if high>=low:return true
 return false

var impacts=preload("res://rain_impacts.gd").new()
func prime(g):
 impacts.prime(g)

func tick(g,dt):
 if dt<=0.:return
 if g.weather_amount<=.01 and impacts.count==0 and not impacts.priming:return
 var light=.17+.75*g.atmosphere.daylight+.42*g.atmosphere.flash
 material.set_shader_parameter("light",light)
 impacts.tick(g,self,dt,light)
