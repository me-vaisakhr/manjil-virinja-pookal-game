extends SceneTree
# Exercise final world-space foot meshes, after IK. This same script can
# measure H4 with --baseline. It does not use either version's sole solver.
const Looks=preload("res://identity.gd")
class Trial extends "res://cast.gd":
 var mode="foot"
 var board={}
 var steps=false
 func surface_height(_x,z):return clampf(-z/.94,0.,1.)*.34 if steps else 0.
var faults={}
var frames=0
var contacts=0
var slide=0.
var vertical=0.
var stair_error=0.
var brake_height=0.
var oldest=0.
var youngest=0.
var roll=0.
var max_lift=0.
var biggest_jump=0.
var baseline=OS.get_cmdline_user_args().has("--baseline")
func check(ok,why):
 if not ok:faults[why]=true
func _initialize():run.call_deferred()

func sole_points(m):
 var points=[]
 for foot in m.feet:
  var row=PackedVector3Array()
  for v in foot.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
   if v.y<-.017:row.append(v)
  check(row.size()>10,"sampleable shoe")
  points.append(row)
 return points

func flat(g,m,points,v,hz):
 var dt=1./hz
 var previous=[null,null]
 var old=[-1,-1]
 var last=[null,null]
 var beats=0
 var peak=0.
 for n in range(-hz,hz*2):
  m.root.position.z-=dt*v
  g.pose(m,dt,v)
  if n<0:continue
  frames+=1
  if m.heels:beats+=1
  peak=maxf(peak,absf(m.body.rotation.z))
  for i in 2:
   var xform=m.feet[i].global_transform
   check(xform.is_finite(),"finite feet")
   var level=INF
   var index=0
   var axis=xform.basis.transposed().y
   for j in points[i].size():
    var val=points[i][j].dot(axis)
    if val<level:
     index=j
     level=val
   level+=xform.origin.y
   max_lift=maxf(max_lift,level)
   if last[i]!=null:biggest_jump=maxf(biggest_jump,last[i].distance_to(xform.origin)/(v*dt))
   last[i]=xform.origin
   if m.grounded[i]==null:
    previous[i]=null
    continue
   contacts+=1
   vertical=maxf(vertical,absf(level))
   var pt=xform*points[i][index]
   if previous[i]!=null and old[i]==index:slide=maxf(slide,previous[i].distance_to(pt))
   old[i]=index
   previous[i]=pt
 check(beats>=2 and beats<=10,"step events at "+str(v))
 roll=maxf(peak,roll)
 if v<2. and m.profile.age>65:oldest=peak
 if v<2. and m.profile.age<14:youngest=peak

func steps(g,m,points,dir):
 g.steps=true
 g.verandas.add(Vector3(0.,0.,-.94),Basis.IDENTITY,1.)
 m.root.rotation.y=0. if dir>0 else PI
 for n in range(-35,165):
  var amount=n*.91/60.
  m.root.position.z=-amount if dir>0 else amount-.94
  m.root.position.y=g.surface_height(0.,m.root.position.z)
  g.pose(m,1./60.,.91)
  if n<0 or n*.91/60.>.94:continue
  frames+=1
  for i in 2:
   var tr=m.feet[i].global_transform
   for v in points[i]:
    var p=tr*v
    var level=g.verandas.height(floori(-p.z/.31))
    stair_error=maxf(stair_error,level-p.y)
 g.steps=false
 g.verandas.runs.clear()
 m.root.rotation.y=0.
 m.root.position=Vector3.ZERO

func turns(g,m):
 var dt=1./60.
 var peak=0.
 for n in 180:
  var speed=1.5 if n<75 else 0.
  var a=3.09+1.53*smoothstep(5.,54.,n)-1.9*smoothstep(87.,129.,n)
  m.root.rotation.y=wrapf(a,-PI,PI)
  m.root.position+=Vector3(-sin(a),0.,-cos(a))*speed*dt
  g.pose(m,dt,speed)
  g.finish_clothes(m)
  frames+=1
  if n<70:peak=maxf(peak,absf(m.body.rotation.z))
  if n>170:
   for foot in m.feet:
    brake_height=maxf(brake_height,absf(foot.global_position.y-.061*m.root.scale.x))
 check(peak>.104,"corner lean")
 check(m.stride==0. and not m.heels,"stop")
 g.pose(m,dt,0.,2)
 check(not m.has("footwork"),"seated reset")
 m.root.position=Vector3(21.,0.,0.)
 g.pose(m,dt,0.)
 for f in m.feet:check(f.global_position.distance_to(m.root.position)<.23,"reset after transport")

func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 for id in [0,4,5,7,11,13,14,16]:
  var p=Looks.preset(id)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  m.pedestrian=true
  m.avatar=(id%2==0)
  m.phase=.31
  var points=sole_points(m)
  for hz in [30,60]:
   for v in [1.22,2.58,4.7,6.35]:
    m.root.position=Vector3.ZERO
    flat(g,m,points,v,hz)
  steps(g,m,points,1)
  steps(g,m,points,-1)
  turns(g,m)
  m.root.free()
 print("Gait ",frames," frames, ",contacts," support samples. Peak absolute error in m on flat terrain ",vertical,", same-vertex slip ",slide,", riser penetration ",stair_error,", stop ",brake_height)
 print("Max swing ",max_lift,", stride speed ratio ",biggest_jump,", peak lean ",roll,", elder ",oldest,", child ",youngest)
 check(contacts>3000,"support samples")
 check(vertical<.0001,"stance contact")
 check(slide<.00012,"planted vertex slide")
 check(stair_error<.0005,"tread clearance")
 check(brake_height<.001,"both feet settle")
 if not baseline:
  for key in faults:printerr("FAIL ",key)
  print("H5 failures ",faults.size())
 g.free()
 quit(int(not baseline and not faults.is_empty()))
