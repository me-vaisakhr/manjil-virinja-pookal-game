extends SceneTree
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass
var world
func _init():call_deferred("go")
func go():
 world=Trial.new()
 root.add_child(world)
 world.set_physics_process(false)
 world.jeep.freeze=true
 world.muted=true
 var g=world
 var min_x=[100.,100.]
 var max_x=[-100.,-100.]
 var dry=true
 var sluice=true
 var reachable=true
 var moor=true
 var k=0
 var best=99.
 for i in 500:
  g.actor.position=Vector3(-10.,0.,2.)
  g.update_life(1./30.)
  for j in 2:
   var p=g.cast[j+2].root.position
   min_x[j]=minf(min_x[j],p.x)
   max_x[j]=maxf(max_x[j],p.x)
   if p.z<11.15 or p.z>12.85:dry=false
   best=minf(best,p.distance_to(g.new_markers.Sluice))
   g.pos=p
   g.update_prompt()
   if g.active!=g.jobs_done[j]:reachable=false
  g.pos=Vector3(16.4,0,12.45)
  g.update_prompt()
  if g.active!="Sluice":sluice=false
  g.pos=g.markers.Canoe
  g.update_prompt()
  if g.active!="Canoe":moor=false
  k+=1
 print("dry=",dry," sluice=",sluice," reachable=",reachable," canoe=",moor," x ranges=",min_x," to ",max_x," distance to sluice=",best," ",k," frames")
 quit()
