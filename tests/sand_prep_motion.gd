extends "res://tests/sand_motion.gd"

class Sieve extends Node3D:
 var multimesh=self
 var visible_instance_count=0
 var scale0=1.
 var hits=0
 var landed=0
 func set_instance_transform(_index,frame):
  var p=frame.origin*scale0
  var depth=-p.z-1.01
  if absf(depth-p.y/tan(.96))<.02 and absf(p.x)<.52 and p.y>.56:hits+=1
  if absf(depth-.69)<.42 and absf(p.x)<.52 and p.y<.46:landed+=1

class Heap extends Node3D:
 var multimesh=self
 var visible_instance_count=0
 var scale0=1.
 var height=0.
 var landed=0
 func set_instance_transform(_index,frame):
  var p=frame.origin*scale0
  if absf(p.y-height)<.055 and absf(-p.z-.98)<.185:landed+=1

func rehearse(g,h,action):
 var ankles=[]
 var first=[]
 var prev=[]
 var path=[0.,0.]
 var size0=h.root.global_basis.get_scale().x
 var strokes=0
 var pressed=false
 for j in 181:
  var t=j/180.
  clock+=DT
  Motion.pose(g,h,action,t,clock)
  var props=h.sand_work.props
  for i in 2:
   var p=h.root.to_local(h.feet[i].global_position)
   var hand=palm(h,i)
   if j==0:
    ankles.append(p)
    first.append(hand)
    prev.append(hand)
   check(p.distance_to(ankles[i])<.002,"sliding foot during "+action)
   var step=hand.distance_to(prev[i])
   path[i]+=step
   check(step<.06,"jump in "+action+" hand at "+str(t))
   prev[i]=hand
   if j==180:check(first[i].distance_to(hand)<.002,"loop seam during "+action)
  var shovel=action in ["screen","level"]
  check(visible(props,"Shovel")==shovel,"missing or stray shovel in "+action)
  check(visible(props,"Pencil")==(action=="record"),"wrong tool in "+action)
  if shovel:
   var tool=props.Shovel.transform
   for i in 2:grip(h,i,tool*(-F*(Motion.SHAFT-Motion.GRIP*i)))
   if action=="level":
    var edge=tool*(Basis(X,.64)*(F*.141-U*.006))
    check(edge.y>=0. and (t<.39 or t>.84 or edge.y<.01),"blade clear while dragging")
   elif visible(props,"Pour") and not props.Pour is Sieve:
    props.Pour.free()
    props.Pour=Sieve.new()
    props.Pour.scale0=size0
    h.root.add_child(props.Pour)
  elif action=="sort" and t>=.25 and t<=.75:
   grip(h,0,props.Pebble.position+U*.025)
   if t<.26 or t>.74:check(props.Pebble.position.y<=.034,"stone off the ground")
  elif action=="record":
   grip(h,1,props.Ledger.transform*Vector3(.092,-.035,0.))
   grip(h,0,props.Pencil.transform*Vector3(-.046,.061,.012))
   var p=props.Ledger.transform.affine_inverse()*props.Pencil.position
   check(p.y>.017 and absf(p.x)<.12 and absf(p.z)<.082,"pencil through or off the page")
   if p.y<.019 and not pressed:strokes+=1
   pressed=p.y<.019
 check(path[0]>.3,action+" idle")
 if action=="record":check(strokes==2,"missing entries in wage book")
 if action=="screen":
  var pour=h.sand_work.props.Pour
  check(pour.hits>20 and pour.landed>20,"sand missed sieve or heap")

func river(g,h,grade):
 var size0=h.root.global_basis.get_scale().x
 g.grade0=h.root.global_basis.z.normalized()*grade
 var base=h.root.global_position
 base.y=g.surface_height(base.x,base.z)
 h.root.global_position=base
 var submerged=0
 var lifted=0
 var previous=null
 for action in ["wet_return","dredge","wet_lift"]:
  for j in 181:
   var t=j/180.
   if action=="wet_return":t=.8+.2*t
   clock+=DT
   Motion.pose(g,h,action,t,clock)
   var props=h.sand_work.props
   var bowl=props.Pan.transform
   if previous!=null:check(previous.distance_to(bowl.origin)<.1,"pan jumped during "+action)
   previous=bowl.origin
   if action=="dredge":
    var shovel=props.Shovel.transform
    var pos=shovel.origin
    if pos.y-grade*pos.z<0.:submerged+=1
    if pos.y*size0>.51 and visible(props,"Scoop"):lifted+=1
    check(absf(bowl.origin.y-grade*bowl.origin.z)<.012,"pan not on the riverbed")
    if j==90 or j==180:check(absf(props.Sand.scale.y-j/180.)<.001,"river sand missing")
    for i in 2:grip(h,i,shovel*(-F*(Motion.SHAFT-Motion.GRIP*i)))
   elif action=="wet_lift" and t>=.218 or action=="wet_return" and t<=.956:
    for i in 2:grip(h,i,bowl*(Motion.RIM*Vector3(i*2.-1.,1.,1.)))
 check(submerged>5 and lifted>18,"shovel not reaching bed or clearing water")
 g.grade0=Vector3.ZERO
 h.root.global_position=Vector3(base.x,0.,base.z)
 var props=h.sand_work.props
 props.Pour.free()
 var heap=Heap.new()
 heap.scale0=size0
 h.root.add_child(heap)
 props.Pour=heap
 for height in [.2,.56]:
  h.sand_heap=height
  heap.height=height
  heap.landed=0
  for j in 121:
   clock+=DT
   Motion.pose(g,h,"dump",j/120.,clock)
  check(heap.landed>40,"sand missed shore mound")

func shore(g,h):
 var size0=h.root.global_basis.get_scale().x
 var previous=null
 var cut=0
 var vertices=PackedVector3Array()
 for action in ["return","dig","lift"]:
  for j in 121:
   var t=j/120.
   if action=="return":t=.8+.2*t
   clock+=DT
   Motion.pose(g,h,action,t,clock)
   var props=h.sand_work.props
   var bowl=props.Pan.transform
   if previous!=null:check(previous.distance_to(bowl.origin)<.1,"pan jumped on shore")
   previous=bowl.origin
   if vertices.is_empty():vertices=props.Pan.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
   if bowl.origin.y<.7:
    for vertex in vertices:
     var p=(bowl*vertex)*size0
     var r=Vector2(p.x/.93,(p.z+1.25)/.85).length()
     check(p.y>.56*(1.-r),"pan intersected full mound")
     check(absf(p.x)<.71,"pan in the other worker's lane")
   if action=="dig":
    var toe=h.root.to_local(h.feet[0].to_global(Vector3(-.048,-.031,-.152)))
    check(toe.distance_to(bowl.origin)>.236,"toe in pan")
    var shovel=props.Shovel.transform
    var pos=shovel.origin*size0
    var r=Vector2(pos.x/.93,(pos.z+1.25)/.85).length()
    if pos.y<.56*(pow(.2,1./3.)-r):cut+=1
    if visible(props,"Pour") and t<.35:
     check(shovel.origin.distance_to(bowl.origin+U*.456)<.04,"pour misses pan")
 check(cut>6,"blade cannot reach the last pan of sand")

func run():
 var g=Village.new()
 root.add_child(g)
 for height in [155,178,190]:
  var h=person(g,height,1.03)
  var children=h.root.get_child_count()
  for action in ["screen","level","sort","record"]:
   rehearse(g,h,action)
  shore(g,h)
  for grade in [.25,.31]:river(g,h,grade)
  Motion.clear(h)
  check(h.root.get_child_count()==children,"leftover tools")
 print("Sand preparation motion problems ",problems,", worst grip error ",snappedf(worst*1000.,.01)," mm")
 quit(int(problems>0))
