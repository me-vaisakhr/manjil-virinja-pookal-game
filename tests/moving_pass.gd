extends SceneTree
# Synthetic straight stretch using the production scan, lane change, braking
# and swept clearance tests. Recreate every frame of each encounter.
const Brain=preload("res://road_brain.gd")
const Hull=preload("res://separation.gd")
const Passing=preload("res://passing_lane.gd")
class Road extends Node3D:
 const CHANNEL_X=200.
 const DECK_HALF=11.
 var walls=StaticBody3D.new()
 var bicycle
 var bus
 var traffic=[]
 var cars_clock=0.
 func road_distance(x,_z):return absf(x)
 func surface_height(_x,_z):return 0.
 func closest_span(_z):return 0.

var failed=0
func check(ok,line):
 if not ok:failed+=1
 print("PASS " if ok else "FAIL ",line)

func _initialize():run.call_deferred()
func run():
 var g=Road.new()
 root.add_child(g)
 g.add_child(g.walls)
 g.walls.set_meta("district_grid",{})
 var route=Curve3D.new()
 for j in 260:route.add_point(Vector3(1.65,.49,j))
 var car=Node3D.new()
 var slow=Node3D.new()
 var opposing=Node3D.new()
 for n in [car,slow,opposing]:g.add_child(n)
 var c={"driver":"Mohan","model":"taxi","body":car,"path":route,"loop":false,"lane":5}
 var b=Brain.new()
 var profiles=[]
 for name in ["Mohan","Ravi","Salim","Mani","Azeez","Sasi"]:
  var sample={"driver":name,"plan":{}}
  Passing.profile(sample)
  profiles.append(Passing.pace(sample,8.,.05))
 check(profiles.max()-profiles.min()>.5,"drivers have different habits "+str(profiles))
 for spec in [["bike",4.2],["scooter",5.7],["cart",1.6],["bicycle",3.2],["opposing",3.2],["junction",3.8],["turnaround",3.8],["wall",3.8],["accelerating",3.8]]:
  var label=spec[0]
  var role=label if label in Passing.SLOW else "bike"
  var velocity=spec[1]
  b.junctions.clear()
  b.commuters.clear()
  if label=="turnaround":b.commuters.append({"turns":[{"centre":Vector2(0.,45.),"radius":2.7}]})
  if label=="junction":b.junctions.append(Vector2(0.,45.))
  if label=="wall":g.walls.set_meta("district_grid",{Vector2i(-1,4):[[Vector2(-.65,36.),Vector2(.63,2.),0,null]]})
  else:g.walls.set_meta("district_grid",{})
  b.reset(c)
  c.vel=7.7
  c.d=20.
  car.transform=b.pose(c,c.d)
  slow.transform=Transform3D(Basis(Vector3.UP,PI if role in ["cart","bicycle"] else 0.),Vector3(1.65,0.,34.))
  opposing.transform=Transform3D(Basis(Vector3.UP,PI),Vector3(-1.65,0.,92.))
  var clearance=INF
  var offset=0.
  var forbid=label in ["opposing","junction","turnaround","wall"]
  var dt=1./30.
  for j in (27 if forbid else 400):
   b.space.clear()
   b.by_body.clear()
   var me=b.add(car,Vector2(.85,2.12),c.vel,0.,false,false,"taxi")
   var lead=b.add(slow,Vector2(1.02,2.68) if role=="cart" else Vector2(.38,1.07),velocity,0.,false,role=="bicycle",role)
   if label=="opposing":b.add(opposing,Vector2(1.02,2.24),10.,0.,false,false,"lorry")
   if label=="accelerating" and j>22:velocity=move_toward(velocity,6.4,2.*dt)
   var goal=b.limit(g,c,8.4,dt)
   c.vel=move_toward(c.vel,goal,dt*(2.1 if goal>c.vel else 4.))
   b.advance(g,c,c.vel*dt)
   offset=maxf(offset,1.65-car.position.x)
   clearance=minf(clearance,-Hull.depth(me.p,me.x,me.h,lead.p,lead.x,lead.h))
   slow.position.z+=velocity*dt
   opposing.position.z-=10.*dt
   g.cars_clock+=dt
  if forbid:check(offset<.02,"defer passing for "+label+" "+str(offset))
  else:
   var ahead=car.position.z-slow.position.z
   check(offset>1.3 and ahead>3. and c.plan.is_empty() and absf(car.position.x-1.65)<.015 and clearance>.19,label+"  shift %.2f  gap %.2f  ahead %.2f"%[offset,clearance,ahead])
 g.free()
 quit(failed)
