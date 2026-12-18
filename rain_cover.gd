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
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform int roof_count = 0;
uniform vec4 planes[72];
varying vec3 spot;
void vertex() {
 spot=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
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
 ALBEDO=vec3(0.81,0.88,1.0);
 ALPHA=0.35*smoothstep(0.25,0.9,length(VERTEX));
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

func collect(g):
 count=0
 included.clear()
 var observer=g.actor.global_position
 # Prioritize the occupied cabin, including boarding and loan handovers.
 if g.loan.art:vehicle(g.loan.art,observer)
 if g.mode=="ride" and g.ride:vehicle(g.ride.art,observer)
 vehicle(g.bus_art,observer)
 vehicle(g.jeep_art,observer)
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
