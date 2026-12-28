extends SceneTree
# Run with --stream-terrain --safe-gpu --iphone-start and a fresh data folder.
var failures=0

func check(ok,label):
 if not ok:
  push_error(label)
  failures+=1

func _initialize():run.call_deferred()
func run():
 var g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 g.distance_lod.safe=true
 g.distance_lod.phone=false
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 g.test=true
 var yards=g.phone_plots
 var positions=hash(g.courts)
 var count=g.walls.get_child_count()
 var main_state=g.rng.state
 var local_state=yards.rng.state
 var lots=yards.pending_lots
 var live=lots.filter(func(row):return row.mesh!=null).size()
 print("At spawn ",live," / ",lots.size()," courtyard meshes, ",count," wall shapes")
 check(live>0 and live<lots.size() and lots.size()==g.courts.size(),"Distant plots asleep")
 check(count==8593 and positions==3134216257,"Reference A10 collision count and layout")
 for i in 30:yards.stream(g.cam.global_position,g.cam.far)
 check(live==lots.filter(func(row):return row.mesh!=null).size(),"A stationary player does not start a second ring of visual uploads")
 # Run, then backtrack at a vehicle pace. Every courtyard inside the
 # current range must have a visual, even between prefetch updates.
 for i in 120:
  var eye=g.cam.global_position+Vector3(.12,0.,-.48)*mini(i,119-i)
  var reach=32. if i<30 or i>=90 else 24.
  yards.stream(eye,reach)
  for lot in lots:
   if Vector2(eye.x,eye.z).distance_to(lot.center)<=reach+lot.radius:
    check(lot.mesh!=null,"No visible gap on the road "+str(i))
 # Visit plots around the map, then double back through previously released lots.
 var prev=null
 var expected={}
 for lap in 2:
  for i in range(0,lots.size(),9):
   var lot=lots[i]
   var eye=lot.args[0]+Vector3.UP*1.6
   yards.stream(eye,32.)
   for other in lots:
    if other.center.distance_to(lot.center)<=32.+other.radius:
     check(other.mesh!=null,"Streaming left a gap in visible courtyard "+str(i))
   var surface=lot.mesh.mesh._get_surfaces()[0]
   var signature=hash([surface.vertex_data,surface.attribute_data,surface.index_data])
   if lap:check(expected[i]==signature,"Stable rebuilt mesh "+str(i))
   else:expected[i]=signature
   var handle=lot.mesh
   yards.stream(eye,32.)
   check(lot.mesh==handle,"No duplicate while stationary")
   prev=handle
   await process_frame
 yards.stream(Vector3(4000,30,4050),32.)
 await process_frame
 check(not is_instance_valid(prev),"Released the last distant lot")
 check(lots.all(func(row):return row.mesh==null),"Released courtyard visuals")
 check(g.walls.get_child_count()==count and hash(g.courts)==positions,"Immutable court and wall data")
 check(yards.rng.state==local_state and g.rng.state==main_state,"Stream-independent world and local RNG")
 print("Courtyard trips ",expected.size()*2," failures ",failures)
 quit(1 if failures else 0)
