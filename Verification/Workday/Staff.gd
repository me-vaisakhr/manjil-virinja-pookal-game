extends SceneTree
class Brain:
 func cross_safe(a,b):return true
class Site:
 extends "res://living.gd"
 var actor=Node3D.new()
 var jobs={}
 var traffic_brain=Brain.new()
 var chaya=preload("res://chaya.gd").new()
 var staff_jobs=preload("res://staff_jobs.gd").new()
 var markers={}
 var jobs_done=["Leela","Mani","Gopi"]
 var raining=false
 var hero
 func surface_height(_x,_z):return 0.
 func building_y(_x,_z):return 0.
func _initialize():
 call_deferred("run")
func run():
 var g=Site.new()
 root.add_child(g)
 g.add_child(g.actor)
 g.actor.position=Vector3(13.,0.,-9.)
 var j=g.staff_jobs
 for p in [Vector3.ZERO,Vector3(-6.34,.32,5),Vector3(13,.005,11.49),Vector3(18.49,.005,12.48),Vector3(5.5,0,-4.6),Vector3(8,.32,-15.34),Vector3(44.53,0,-28.95)]:
  g.person(p,Color.WHITE,Color.WHITE)
  if g.cast.size()>1:g.villagers_home.append(p)
 g.hero=g.cast[0]
 g.chaya.setup(g)
 j.setup(g)
 var dt=1./24.
 var max_err=0.
 var tracks={}
 for frame in 2500:
  if frame==280:g.jobs={"Leela":true,"Mani":true,"Gopi":true}
  for i in range(2,7):
   var m=g.cast[i]
   m.attention=0.
   if i>=5:g.pose(m,dt,0.)
   j.move_worker(g,i,dt,false)
   g.finish_clothes(m)
   tracks[j.describe(g,i).current]=true
  j.tick(g,dt)
  for i in range(2,5):
   var m=g.cast[i]
   var s=j.workers[i]
   if s.cup.node.visible:
    max_err=maxf(max_err,s.cup.node.to_global(s.cup.wrist).distance_to(m.hands[1].global_position))
   if i==3 and s.item.visible and frame%120==0:print("bobber ",s.item.global_position)
 for i in range(2,7):
  print(i," rounds ",j.workers[i].round," item ",j.workers[i].item.visible," holding ",g.cast[i].hands[1].visible)
 print(tracks.keys()," grip error ",max_err)
 quit()
