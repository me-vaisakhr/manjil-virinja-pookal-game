extends SceneTree
const Sole=preload("res://sole_contact.gd")
const Identity=preload("res://identity.gd")
class Trial extends "res://cast.gd":
 func surface_height(_x,_z):return 0.

var faults={}
var samples=0
var peak=0.
var slip=0.
var old_peak=0.
var old_slip=0.
func check(ok,key):
 if not ok:faults[key]=true

func measure(g,p,side):
 g.cobble(p,side)
 var obj=g.b.flush(g)
 var vertices=obj.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var last=Vector3.INF
 var previous=0.
 var prev_angle=0.
 for n in range(-140,66):
  var a=n*.01
  var c=cos(a)
  var s=sin(a)
  var low=INF
  var plant=Vector3.ZERO
  for v in vertices:
   var y=v.y*c-v.z*s
   if y<low:
    low=y
    plant=v
  var sample=Sole.sample(p,a)
  var h4=.035*c-.051*s+Vector2(.026*c,.136*s).length()
  peak=maxf(peak,absf(low+sample.x))
  old_peak=maxf(old_peak,absf(low+h4))
  check(absf(low+sample.x)<.00001,"clearance "+str(p.footwear))
  if n==0:check(absf(sample.x-.061)<.000001 and absf(sample.y)<.000001,"level")
  if last==plant:
   # With one contact vertex, pitching the foot must leave its z fixed.
   var raw=plant.y*(s-sin(prev_angle))+plant.z*(c-cos(prev_angle))
   old_slip=maxf(old_slip,absf(raw))
   var delta=absf(raw+sample.y-previous)
   slip=maxf(slip,delta)
   check(delta<.000001,"sole slip")
  check(is_equal_approx(Sole.support(p,a),sample.x) and is_equal_approx(Sole.roll(p,a),sample.y),"support and roll")
  check(n==-140 or sample.y>previous and sample.y-previous<.002,"continuous roll")
  last=plant
  previous=sample.y
  prev_angle=a
  samples+=1
 obj.free()

func _initialize():run.call_deferred()
func run():
 var g=Trial.new()
 root.add_child(g)
 g.b.anatomical=true
 for shoe in 4:
  for build in [1,3]:
   var p=Identity.preset(11)
   p.footwear=shoe
   p.build=build
   for side in [-1,1]:measure(g,p,side)
 check(old_peak>.002 and old_slip>.0005,"baseline drift reproduced")
 print("H5 sole ",samples," pitches, peak clearance error H4 ",old_peak," H5 ",peak," m, peak same-vertex drift per .01 rad H4 ",old_slip," H5 ",slip," m, ",faults.size()," failures")
 for key in faults:printerr(key)
 g.free()
 quit(int(not faults.is_empty()))
