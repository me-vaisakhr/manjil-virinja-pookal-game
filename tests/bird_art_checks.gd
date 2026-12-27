extends SceneTree
const Birds=preload("res://perching_birds.gd")
var art=Birds.new()
var checks=0
var failures=0

func _initialize():run.call_deferred()

func check(ok,kind,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL bird ",kind," ",label)

func make(kind):
 var body=Node3D.new()
 root.add_child(body)
 var r=art.make(body,kind)
 r.merge({"body":body,"kind":kind,"phase":.34})
 return r

func valid_skin(data):
 var points=data[Mesh.ARRAY_VERTEX]
 var bones=data[Mesh.ARRAY_BONES]
 var weights=data[Mesh.ARRAY_WEIGHTS]
 if bones.size()!=points.size()*4 or weights.size()!=bones.size():return false
 for i in points.size():
  if not points[i].is_finite():return false
  var total=0.
  for k in range(i*4,i*4+4):
   if not is_finite(weights[k]) or weights[k]<0. or bones[k] not in [0,1]:return false
   total+=weights[k]
  if absf(total-1.)>.0001:return false
 return true

# Skin the forwardmost vertex rather than assuming a rigid bill or using
# the nominal modelling coordinates. The feet land at local Y = -.146.
func bill_y(r,data):
 var points=data[Mesh.ARRAY_VERTEX]
 var tip=0
 for i in points.size():
  if points[i].z<points[tip].z:tip=i
 var p=Vector3.ZERO
 for k in range(tip*4,tip*4+4):
  var bone=r.gaze.get_bone_pose(data[Mesh.ARRAY_BONES][k])
  p+=(bone*points[tip])*data[Mesh.ARRAY_WEIGHTS][k]
 return (r.torso.transform*p).y

func run():
 for kind in [Birds.CROW,Birds.MYNA,Birds.DOVE,Birds.KOEL]:
  var r=make(kind)
  var other=make(kind)
  art.pose(r,0.,0.,0.)
  var folded=r.torso.mesh
  var data=folded.surface_get_arrays(0)
  check(valid_skin(data),kind,"folded weights")
  check(folded==other.torso.mesh and r.legs.mesh==other.legs.mesh and r.wings[0].mesh==other.wings[0].mesh and r.wings[1].mesh==other.wings[1].mesh,kind,"shared templates")
  var gaze=r.gaze.get_bone_pose(1)
  var rest=r.torso.transform
  art.pose(r,2.5,0.,0.)
  check(not r.gaze.get_bone_pose(1).is_equal_approx(gaze),kind,"perched head scans")
  art.pose(r,0.,1.,0.)
  var y=bill_y(r,data)
  check(absf(y+.146)<.009,kind,"feeding tip Y = "+str(y))
  art.pose(r,0.,0.,1.)
  var open=r.torso.mesh
  check(open!=folded and open.surface_get_array_index_len(0)<folded.surface_get_array_index_len(0),kind,"flight removes folded coverts")
  check(valid_skin(open.surface_get_arrays(0)),kind,"flight weights")
  check(r.legs.scale.y>0. and r.legs.scale.y<.95,kind,"legs retract")
  check(other.torso.mesh==folded and other.legs.scale==Vector3.ONE and other.gaze.get_bone_pose(1)==Transform3D.IDENTITY,kind,"nearby bird stays at rest")
  art.pose(other,0.,0.,1.)
  check(other.torso.mesh==open,kind,"shared flight template")
  art.pose(r,0.,0.,0.)
  check(r.torso.mesh==folded and r.legs.scale==Vector3.ONE and r.torso.transform.is_equal_approx(rest) and r.gaze.get_bone_pose(1).is_equal_approx(gaze),kind,"restored landing pose")
 print("Small bird art ",checks-failures," passed, ",failures," failed")
 quit(int(failures>0))
