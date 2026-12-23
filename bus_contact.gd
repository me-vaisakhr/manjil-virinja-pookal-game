extends RefCounted
# The service curve sets horizontal position and heading. Its centre
# tangent can be well above both axles on a crest. Fit the actual tyre
# footprints, keeping the traffic origin and the seating frame together.
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var wheels=[]
var owner_id=0
var patch_material:ShaderMaterial
var prior=Transform3D.IDENTITY

func release():
 for w in wheels:
  if is_instance_valid(w.node):w.node.position=w.rest-UP*w.node.get_meta(&"tyre_drop",0.)
  if is_instance_valid(w.patch):w.patch.queue_free()
 wheels.clear()
 owner_id=0

func _bind(g):
 release()
 owner_id=g.bus_art.get_instance_id()
 if not patch_material:
  patch_material=ShaderMaterial.new()
  patch_material.shader=Shader.new()
  patch_material.shader.code="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment(){
 vec2 p=UV*2.-1.;
 float r=dot(p,p);
 ALBEDO=vec3(.009,.007,.005);
 ALPHA=.52*pow(max(0.,1.-r),2.)+.16*(1.-smoothstep(.03,.24,r));
}"""
 for hub in g.bus_hubs:
  var patch=MeshInstance3D.new()
  patch.mesh=PlaneMesh.new()
  patch.mesh.size=Vector2(.57,.93)
  patch.material_override=patch_material
  patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  patch.visibility_range_end=55.
  patch.visibility_range_end_margin=4.
  g.add_child(patch)
  var rest=hub.position+UP*hub.get_meta(&"tyre_drop",0.)
  wheels.append({"node":hub,"rest":rest,"r":rest.y,"patch":patch,
    "local":g.bus_art.transform*rest,"front":rest.z>0.})

func fit(g):
 if g.bus_hubs.size()!=6 or g.loan.coach:return
 if g.bus_art.get_instance_id()!=owner_id:_bind(g)
 elif g.bus.transform==prior:return
 var center=g.bus.position
 var yaw=Basis(UP,g.bus.rotation.y)
 var front=0.
 var rear=0.
 var roll=0.
 var xx=0.
 var fz=0.
 var rz=0.
 for w in wheels:
  var q=center+yaw*w.local
  var h=g.tyre_height(q.x,q.z)
  roll+=h*w.local.x
  xx+=w.local.x*w.local.x
  if w.front:
   front+=h*.5
   fz=w.local.z
  else:
   rear+=h*.25
   rz=w.local.z
 var pitch=(front-rear)/(fz-rz)
 var crossfall=roll/xx
 var frame=yaw*Basis(X,-atan(pitch))*Basis(Z,atan(crossfall))
 center.y=rear-pitch*rz
 g.bus.transform=Transform3D(frame,center)
 for w in wheels:
  var p=center+frame*w.local
  # A rolling tyre on a grade touches at a point offset from its hub.
  var h=g.tyre_height(p.x,p.z)
  var radius=w.r-w.node.get_meta(&"tyre_drop",0.)
  var lift=(h+radius*sqrt(1.+pitch*pitch)-p.y-.002)/frame.y.y
  var q=p+frame.y*lift
  lift+=(g.tyre_height(q.x,q.z)-h)/frame.y.y
  w.node.position=w.rest+UP*lift
  q=p+frame.y*lift
  var x=yaw.x*.22
  var z=yaw.z*.24
  var dx=g.tyre_height(q.x+x.x,q.z+x.z)-g.tyre_height(q.x-x.x,q.z-x.z)
  var dz=g.tyre_height(q.x+z.x,q.z+z.z)-g.tyre_height(q.x-z.x,q.z-z.z)
  q.y=g.tyre_height(q.x,q.z)+(.019 if g.crossing_at(q.x,q.z) else .006)
  w.patch.global_transform=Transform3D(yaw*Basis(X,-atan(dz/.48))*Basis(Z,atan(dx/.44)),q)
 prior=g.bus.transform
