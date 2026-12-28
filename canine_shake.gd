extends RefCounted
# The yard dog's coat soaks up rain outside. One spell of exposure buys
# one shake when the shower ends or the dog makes it under the roof.
const DURATION=2.45
const START=.41
const HALF_PERIOD=.151
const BURSTS=9
const PER_BURST=14
var soaked=0.
var pending=false
var elapsed=-1.
var spray:MultiMeshInstance3D
var drops=[]

func busy():
 return pending or elapsed>=0.

func _exposed(g,root):
 if not g.raining:return false
 # The rain mask only includes nearby roofs. The kennel works even when
 # the dog reaches it off camera. Let him get all the way onto his mat.
 var p=root.global_position
 if "village_dog" in g and g.village_dog:
  var daily=g.village_dog.daily
  if is_instance_valid(daily.kennel) and absf(p.x-daily.den.x)<1.1 and absf(p.z-daily.den.z)<.95:
   return not daily.at_home
 return not ("rain_cover" in g and g.rain_cover and g.rain_cover.covered_below(p+Vector3.UP*.48))

func advance(g,rig,dt,state,scared):
 if elapsed<0.:
  if not "raining" in g:return
  if _exposed(g,rig.root):
   soaked=minf(1.,soaked+dt*(.39+.73*g.weather_amount if "weather_amount" in g else .93))
   pending=false
   return
  if soaked<1.:
   soaked=maxf(0.,soaked-dt*.25)
   return
  pending=true
  if not state in ["stand","shake"] or scared:return
  pending=false
  soaked=0.
  elapsed=0.
 elapsed+=dt
 # Companion controls and traffic avoidance always interrupt the shake.
 if elapsed>=DURATION or scared or not state in ["stand","shake"]:
  elapsed=-1.
  if spray:spray.hide()
  return
 _twist(rig)
 _scatter(rig.root)

# Brace, tuck the muzzle, then send an oscillation from the skull back
# towards the hips. Apply it before the leg solver so the pads stay fixed.
func _twist(r):
 var t=elapsed
 var brace=smoothstep(0.,.34,t)*(1.-smoothstep(1.84,2.4,t))
 var amp=smoothstep(.26,.52,t)*(1.-smoothstep(1.40,1.96,t))
 var phase=PI*(t-START)/HALF_PERIOD
 var roll=sin(phase)*amp
 var body=sin(phase-1.08)*amp
 var swing=sin(phase-.53)*amp
 r.spine.position.x-=.041*body
 r.spine.position.y-=.046*brace+.013*absf(body)
 r.spine.rotation.z+=.205*body
 r.spine.rotation.y+=.104*body
 r.neck.rotation.x-=.51*brace
 r.neck.rotation.y+=.30*swing
 r.head.rotation.x+=.40*brace
 r.head.rotation.y+=.22*roll-.16*brace*(1.-amp)
 r.head.rotation.z+=.83*roll
 for i in 2:
  r.eyes[i].scale.y*=1.-.95*brace
  # The loose ear tips continue their swing past the head reversal.
  var side=1.-i*2.
  r.ears[i].rotation.x+=.41*brace+.28*side*roll
  r.ears[i].rotation.z+=.37*side*brace+.57*amp*sin(phase-1.56)
 for i in r.tail.size():
  var trailing=sin(phase-2.-.37*i)*amp
  r.tail[i].rotation.y+=(.38 if i==0 else .108)*trailing
  r.tail[i].rotation.x+=(.47 if i==0 else .093)*brace

# All drops share one mesh. Sample short, alternating fans from the
# ears, scruff and flank, each ballistic path fixed at emission time.
func _build(root):
 var bead=SphereMesh.new()
 bead.radial_segments=5
 bead.rings=2
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 bead.material=mat
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=true
 batch.mesh=bead
 batch.instance_count=PER_BURST*BURSTS
 batch.visible_instance_count=0
 spray=MultiMeshInstance3D.new()
 spray.name="CoatSpray"
 spray.multimesh=batch
 spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(spray)
 var rng=RandomNumberGenerator.new()
 rng.seed=29972
 for i in BURSTS:
  var side=-1. if i%2==0 else 1.
  for j in PER_BURST:
   var along=pow(rng.randf(),1.4)
   var p=Vector3(.118*side,.592-.126*along,-.52+.81*along)
   var v=Vector3(side*rng.randf_range(.63,2.16),rng.randf_range(.63,2.84),rng.randf_range(-.97,1.03))
   var radius=rng.randf_range(.006,.014)
   var start=START+HALF_PERIOD*i+along*.077+rng.randf_range(.0,.058)
   drops.append([start,p,v,radius,rng.randf_range(.57,.95)])

func _scatter(root):
 var cam=root.get_viewport().get_camera_3d()
 if not cam or elapsed<START or cam.global_position.distance_squared_to(root.global_position)>144. or cam.is_position_behind(root.global_position):
  if spray:spray.hide()
  return
 if not spray:_build(root)
 var batch=spray.multimesh
 var count=0
 for drop in drops:
  var age=elapsed-drop[0]
  if age<0. or age>.68:continue
  var p=drop[1]+drop[2]*age+Vector3.DOWN*(4.905*age*age)
  if p.y<.01:continue
  var v=drop[2]+Vector3.DOWN*(9.81*age)
  var d=drop[3]
  var axes=Basis(Quaternion(Vector3.UP,v.normalized())).scaled_local(Vector3(d,d*(1.+.51*v.length()),d))
  batch.set_instance_transform(count,Transform3D(axes,p))
  batch.set_instance_color(count,Color(.81,.94,1.,drop[4]*(1.-smoothstep(.33,.68,age))))
  count+=1
 batch.visible_instance_count=count
 spray.visible=count>0
