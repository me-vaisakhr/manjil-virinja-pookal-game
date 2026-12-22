extends SceneTree
var errors=[]
var g
var f
func _initialize():run.call_deferred()
func check(ok,reason):
 if not ok and not reason in errors:
  printerr("FAIL ",reason)
  errors.append(reason)
func tick(n):
 for i in n:f.tick(g,.1)
func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 f=g.shuttle
 await physics_frame
 g.mode="foot"
 g.actor.position=Vector3(17.,.1,25.)
 g.mins=300.
 g.weather_amount=0.
 tick(4)
 check(f.phase=="closed" and not f.oarsman.root.visible,"Closed before sunrise")
 for i in 2:
  var p=f.entries[i]
  var hit=g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP,1))
  check(hit and absf(hit.position.y-p.y)<.02,"Jetty matches the landing "+str(i))
  check(f.clear_for_player(g.dock_point(i,true),0.),"Independent jetty")
  check(not g.can_float(p,0.),"Jetty blocks a canoe")
 g.mins=435.
 var player_boat=g.canoe.transform
 var observed={}
 var wet=false
 var dry=false
 var depth=INF
 var previous=f.boat.position
 for j in ceili((2.*f.channel.duration+54.)*10.):
  tick(1)
  observed[f.phase]=true
  check(f.boat.position.distance_to(previous)<.27,"Continuous movement")
  previous=f.boat.position
  check(not g.can_float(f.boat.position,f.boat.rotation.y),"Hull protected")
  if f.phase=="cross":
   var rider=f.riders[f.active]
   if f.boat.visible:check(rider.m.root.global_position.distance_to(f.boat.to_global(f.SEAT))<.01,"Seated on the thwart")
   var tip=f.blade.to_global(Vector3.DOWN*1.91)
   if tip.y<-.225:wet=true
   else:dry=true
   for span in [-2.8,-1.6,0.,1.6,2.8]:
    var at=f.boat.to_global(Vector3(0,0,span))
    depth=minf(depth,g.river_depth(at.x,at.z))
  if f.trips==2:break
 print("Trips ",f.trips," phases ",observed.keys()," depth ",depth)
 check(depth>.15 and wet and dry,"Hull depth and paddle stroke")
 check(f.trips==2 and f.bank==0 and observed.size()==6,"Out and back with both boarding cycles")
 check(f.riders[0].side==1 and f.riders[1].side==0,"Different passengers on opposite shores")
 check(g.canoe.transform==player_boat,"Player canoe untouched")
 g.canoe.position=f.channel.sample(0,.5).origin
 for j in 760:
  tick(1)
  if f.delayed:break
 check(f.phase=="cross" and f.delayed,"Yields to personal canoe")
 g.canoe.transform=player_boat
 g.weather_amount=1.
 tick(550)
 check(f.trips==3 and f.phase=="closed","Finish crossing before suspending for a storm")
 g.weather_amount=0.
 g.actor.position=Vector3(450.,0,50.)
 tick(720)
 check(f.trips==4 and not f.boat.visible,"Offscreen crossings continue")
 f.notebook(g)
 g.choose(0)
 check(g.stalls.guided=="Kadavu ferry","Notebook pin")
 g.mins=1100.
 tick(5)
 check(f.phase=="closed","Evening close")
 print("River shuttle · ",errors.size()," failures")
 quit(errors.size())
