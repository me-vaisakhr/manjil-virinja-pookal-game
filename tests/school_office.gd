extends SceneTree
var fails=0
func _initialize():run.call_deferred()

func walk(g,path):
 g.actor.position=path[0]
 g.actor.velocity=Vector3.ZERO
 g.actor.collision_mask=1
 for k in range(1,path.size()):
  var dest=path[k]
  var ok=false
  for tick in 360:
   var d=dest-g.actor.position
   if d.length()<.073:ok=true;break
   g.actor.velocity=Vector3(d.x,0,d.z).normalized()*2.65-Vector3.UP*.7
   g.actor.move_and_slide()
  if not ok:
   var hit=g.actor.get_last_slide_collision()
   var which=""
   if hit:which=str(hit.get_collider()," ",hit.get_position())
   print("BLOCKED ",path[k-1]," -> ",dest," at ",g.actor.position," by ",which)
   fails+=1
   break
 if ok0(path,g):print("PASS ",path[0]," to ",path.back()," via ",path.size()," points")

func ok0(path,g):return g.actor.position.distance_to(path.back())<.073

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.mins=678.
 g.shops.tick(g)
 g.switches.sync(g)
 await physics_frame
 var pavement=Vector3(-6.14,g.surface_height(-6.14,-34.5),-34.5)
 var board=Vector3(-13.15,.78,-36.)
 var desk=Vector3(-10.42,.78,-33.62)
 var steps=Vector3(-8.82,.78,-39.83)
 var gate=Vector3(-7.6,.44,-42.65)
 var turn=Vector3(-8.82,.44,-42.65)
 var porch=Vector3(-8.82,.78,-36.)
 var route=[Vector3(-4.85,g.surface_height(-4.85,-42.65),-42.65),gate,turn,steps,porch,board]
 walk(g,route)
 route.reverse()
 walk(g,route)
 route=[pavement,Vector3(-6.14,g.surface_height(-6.14,-36.),-36.),porch,Vector3(-10.42,.78,-36.),desk]
 walk(g,route)
 route.reverse()
 walk(g,route)
 walk(g,[Vector3(-16.,.44,-35.),Vector3(-16.,.44,-42.65),turn,steps,porch])
 for x in [[desk,"Desk"],[board,"Blackboard"],[g.markers.School,"School"]]:
  g.leave_vehicle(x[0])
  g.update_prompt()
  print("Prompt ",x[1]," => ",g.active," ",g.prompt)
  if g.active!=x[1]:fails+=1
 print("Office failures ",fails)
 quit(fails)
