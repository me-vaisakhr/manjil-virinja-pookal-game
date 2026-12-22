extends SceneTree
# Rehearse a shift on rotated roots. A short adult at the sideboard is
# the tightest reach, and the tallest tests the shovel on its way up.
const Motion=preload("res://sand_motion.gd")
const Identity=preload("res://identity.gd")
const U=Vector3.UP
const F=Vector3.FORWARD
const X=Vector3.RIGHT
const DT=1./60.
var problems=0
var clock=0.
var worst=0.

class Village extends "res://cast.gd":
 var grade0=Vector3.ZERO
 func surface_height(x,z):return grade0.dot(Vector3(x,0.,z))

# The headless rendering server discards MultiMesh instance transforms.
# Capture a second pass at the same point as the real renderer.
class Stream extends Node3D:
 var multimesh=self
 var visible_instance_count=0
 var landing=[]
 var size0=1.
 func set_instance_transform(_index,frame):
  var p=frame.origin*size0
  if p.y<-.9:landing.append(-p.z)

func _initialize():run.call_deferred()

func check(ok,reason):
 if not ok:
  if problems<10:printerr("FAIL ",reason)
  problems+=1

func person(g,height,angle):
 var spec=Identity.preset(2 if height==155 else 3)
 spec.height=height
 return g.person(Vector3(-712.,0.,581.),Color.WHITE,Color.WHITE,0,false,angle,spec)

func palm(h,i):
 return h.root.to_local(h.hands[i].to_global(-U*.052))

func grip(h,i,target):
 var drift=palm(h,i).distance_to(target)
 worst=maxf(worst,drift)
 check(drift<.004,"palm left the grip by "+str(drift))

func visible(props,key):
 return props.has(key) and props[key].visible

func trial(g,h,action,duration):
 var size0=h.root.global_basis.get_scale().x
 var frames=roundi(duration/DT)
 var low=20.
 var board=20.
 var clear_face=20.
 var pours=0
 var walking=action in ["carry","return","walk"]
 var previous=null
 var ankles=[]
 var vertices=PackedVector3Array()
 for j in range(frames+1):
  var t=float(j)/frames
  if walking and (action!="return" or t<.8):
   h.root.position-=h.root.basis.z*.019
   h.root.position.y=clampf((t-.2)*1.25,0.,.5) if action=="carry" else .5
  clock+=DT
  Motion.pose(g,h,action,t,clock)
  var props=h.sand_work.props
  var shovel=action in ["dig","unload"]
  var pan=action in ["dig","lift","carry","tip","return"]
  check(visible(props,"Shovel")==shovel and visible(props,"Pan")==pan,"wrong equipment during "+action)
  check(not visible(props,"Wages"),"stray wages")
  if visible(props,"Pour"):
   check(action in ["dig","tip","unload"],"stray stream")
   if props.Pour.multimesh.visible_instance_count>0:pours+=1
  for i in 2:
   var p=h.root.to_local(h.feet[i].global_position)
   if j==0:ankles.append(p)
   if not walking:check(p.distance_to(ankles[i])<.002,"sliding foot during "+action)
   if walking and t>.652 and t<.76:check(p.y>.048,"foot through raised platform")
  if shovel:
   var scoop=props.Shovel.transform
   for i in 2:grip(h,i,scoop*(-F*(Motion.SHAFT-Motion.GRIP*i)))
   low=minf(low,scoop.origin.y)
   if action=="unload":
    if j==0:vertices=props.Shovel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    for v in vertices:
     var p=scoop*v*size0
     if p.z<-.71:board=minf(board,p.y)
  if action=="dig":
   if j==frames/2:check(absf(props.Sand.scale.y-.5)<.001,"first scoop missing")
   if j==frames:check(absf(props.Sand.scale.y-1.)<.001,"second scoop missing")
  elif pan:
   var bowl=props.Pan.transform
   if j==0:vertices=props.Pan.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
   var face=(h.body.transform*h.head.transform).affine_inverse()*bowl
   for v in vertices:
    var p=bowl*v*size0
    if action=="tip" and p.z<-.42:board=minf(board,p.y)
    var distance=(face*v-Vector3(0.,.169,-.022))/Vector3(.126,.171,.15)
    clear_face=minf(clear_face,distance.length())
   if previous!=null:check(previous.distance_to(bowl.origin)<.1,"pan jumps during "+action+" at "+str(t))
   previous=bowl.origin
   for i in 2:
    if action=="lift" and t<.218:continue
    if action=="return" and ((i==0 and t<.8) or t>.956):continue
    grip(h,i,bowl*(Motion.RIM*Vector3(i*2.-1.,1.,1.)))
   if action in ["carry","lift"]:check(visible(props,"Sand"),"lost sand")
   if action=="return" or (action=="tip" and t>.65):check(not visible(props,"Sand"),"pan did not empty")
   if action=="return" and j==frames:check(bowl.origin.distance_to(Motion.PAN)<.001,"pan left above ground")
 if action in ["dig","unload"]:check(low<0.,"blade never entered sand")
 if action in ["dig","tip","unload"]:check(pours>15,"missing sand stream")
 if action=="tip":check(board>1.39,"pan hit sideboard")
 if action=="unload":check(board>.95,"shovel hit sideboard")
 check(clear_face>1.,"pan through face during "+action)

func climb(g,h):
 var trace=[]
 var difference=.18 if h.profile.height<178 else -.09
 var rise=1.85+difference
 g.grade0=-h.root.global_basis.z.normalized()*difference/3.22
 for j in 242:
  var index=j if j<=120 else 241-j
  clock+=DT
  Motion.pose(g,h,"climb",index/120.,clock)
  if index<76:
   var up=smoothstep(0.,.63,index/120.)
   var rung=roundi(7.*up)
   var toe=h.root.to_local(h.feet[1-rung%2].global_position)+Vector3(0.,-.061,-.116)
   var at=toe*h.root.scale.x+Vector3(0.,(rise+.05)*up,-.58*up)
   var centre=Vector3(0.,rise*rung/7.+(.023 if rung else 0.),-.58*rung/7.)
   check(Vector2(at.y-centre.y,at.z-centre.z).length()<.002,"foot left ladder rung "+str([index,h.profile.height,rung,at,centre]))
  var ankle=h.root.to_local(h.feet[0].global_position)
  if j<=120:trace.append(ankle)
  else:check(ankle.distance_to(trace[index])<.002,"descent left footholds")
 g.grade0=Vector3.ZERO
 check(trace[90].distance_to(trace[0])>.16,"worker never stepped over rail")

func handoff(g,a,b):
 b.root.position=a.root.position-a.root.global_basis.z.normalized()*1.04
 var previous
 var count=0
 for i in 121:
  var t=i/120.
  clock+=DT
  Motion.pose(g,a,"pay",t,clock)
  Motion.pose(g,b,"receive",t,clock)
  var first=a.sand_work.props
  var second=b.sand_work.props
  check(visible(first,"Wages")==(t<.65) and visible(second,"Wages")==(t>=.65),"notes duplicated or lost")
  var wages=first.Wages if t<.65 else second.Wages
  if previous!=null:
   check(wages.global_position.distance_to(previous)<.051,"cash jump at "+str(t))
   if t<.4 and wages.global_position.y>previous.y:count+=1
  previous=wages.global_position
  if t>.6 and t<.68:
   for h in [a,b]:check(wages.global_position.distance_to(h.root.to_global(palm(h,0)))<.072,"cash beyond reach")
 check(count>12,"notes not counted")

func throw_distance(g,h):
 var props=h.sand_work.props
 var stream=Stream.new()
 stream.size0=h.root.scale.x
 h.root.add_child(stream)
 props.Pour.free()
 props.Pour=stream
 for j in 241:
  clock+=DT*.5
  Motion.pose(g,h,"unload",j/240.,clock)
 check(stream.landing.size()>30,"too little sand reaches ground")
 stream.landing.sort()
 if not stream.landing.is_empty():
  var median=stream.landing[stream.landing.size()/2]
  check(absf(median-3.25)<.15,"sand missed the heap")

func run():
 var g=Village.new()
 root.add_child(g)
 var payee=person(g,190,1.03+PI)
 for height in [155,178,190]:
  var h=person(g,height,1.03)
  var state=g.rng.state
  var children=h.root.get_child_count()
  for action in ["dig","lift","carry","tip","return","unload","walk","wait"]:
   trial(g,h,action,{"dig":4.,"return":6.}.get(action,2.))
  climb(g,h)
  handoff(g,h,payee)
  throw_distance(g,h)
  Motion.clear(h)
  Motion.clear(payee)
  check(g.rng.state==state,"pose consumed world randomness")
  check(not h.has("sand_work") and not h.has("pedestrian") and h.root.get_child_count()==children,"tools or flags survived reset")
  check(h.hips.basis.is_equal_approx(Basis.IDENTITY),"hip tilt survived reset")
 print("Sand motion problems ",problems,", worst grip error ",snappedf(worst*1000.,.01)," mm")
 quit(int(problems>0))
