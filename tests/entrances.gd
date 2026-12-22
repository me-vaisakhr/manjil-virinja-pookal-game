extends SceneTree
# Walk both ways along each village lane, using the actual player capsule,
# open gates, the surveyed mesh and the same static collisions as gameplay.
const Plots=preload("res://plots16.gd")
const SOUTH=Vector2(-26,32)
var errors=[]
var trips=0
func _initialize():run.call_deferred()

func walk(g,points):
 var start=points[0]
 g.actor.position=Vector3(start.x,g.surface_height(start.x,start.y)+.03,start.y)
 g.actor.velocity=Vector3.ZERO
 for target in points:
  var arrived=false
  for tick in 1400:
   var p=g.actor.position
   var diff=Vector3(target.x-p.x,0.,target.y-p.z)
   if diff.length()<.074:
    arrived=true
    break
   g.actor.velocity=diff.normalized()*2.55-Vector3.UP*.64
   g.actor.move_and_slide()
  if not arrived:
   errors.append("Unable to reach %s from %s, stopped at %s"%[target,start,g.actor.position])
   return
 trips+=1

func south(g,points):
 for offset in [-.7,0.,.7]:
  var lane=PackedVector2Array()
  for p in points:lane.append(p+Vector2(0.,offset))
  var grade=0.
  for i in range(-205,-32):
   var x=i*.1
   var z=32.+offset
   var rise=g.surface_height(x+.1,z)-g.surface_height(x,z)
   grade=maxf(grade,absf(rise)*10.)
  print("Kadavu South lane offset ",offset," maximum grade ",snappedf(grade,.001))
  if grade>.26:errors.append("Steep South path at offset "+str(offset))
  if offset==0.:continue
  walk(g,lane)
  lane.reverse()
  walk(g,lane)
 # Also walk from beside the player's brick compound into the red path.
 walk(g,PackedVector2Array([Vector2(-15.6,29.35),Vector2(-15.6,32.),points[-1]]))

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.actor.collision_mask=1
 for r in g.gates.all:r.block.disabled=true
 await physics_frame
 for site in g.plantains.sites:
  if Plots.on_lane(site.crown.x,site.crown.z,1.18):
   errors.append("Plantain obscures path at "+str(site.crown))
 var checked=0
 var found=false
 for f in g.frontages:
  if f.get("regional",false) or absf(f.center.x)>79. or absf(f.center.z)>60.:continue
  var center=Vector2(f.center.x,f.center.z)
  var a=center+Vector2(f.forward.x,f.forward.z)*(2.65 if f.kind=="house" else 3.78)
  var points=PackedVector2Array([a])
  for b in f.walk:
   var steps=maxi(1,ceili(a.distance_to(b)*4.))
   for i in steps+1:
    var p=a.lerp(b,float(i)/steps)
    if not Plots.on_lane(p.x,p.y,.41):
     errors.append("Unprotected planting position at "+str(p))
     break
   points.append(b)
   a=b
  if g.road_distance(a.x,a.y)>3.65:errors.append("Incomplete lane at "+str(a))
  if center==SOUTH:
   south(g,points)
   found=true
  walk(g,points)
  points.reverse()
  walk(g,points)
  checked+=1
 if not found or checked<17:errors.append("Missing Kadavu approaches")
 print("Approaches ",checked," completed walks ",trips," errors ",errors)
 quit(int(not errors.is_empty()))
