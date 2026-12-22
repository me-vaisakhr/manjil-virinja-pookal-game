extends SceneTree
# Run as a standalone test with -- --test, without reading or saving player progress.
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass
 func run_checks():pass

func _initialize():call_deferred("verify")

# Test the route the terrain actually draws with a body-width clearance,
# starting outside the operable gate. A painted path alone can cross a wall.
func verify_paths(g):
 var mask=g.ground_shader.get_shader_parameter("paths").get_image()
 var space=g.get_world_3d().direct_space_state
 var probe=PhysicsShapeQueryParameters3D.new()
 var cap=CapsuleShape3D.new()
 cap.height=1.4
 cap.radius=.35
 probe.shape=cap
 probe.collision_mask=1
 var bad=[]
 var dark=[]
 var samples=0
 for f in g.frontages:
  if not f.has("supply"):dark.append(f.center)
  var end=f.walk[-1]
  var ok=g.road_distance(end.x,end.y)<3.65 and f.walk[0]==Vector2(f.entry.x,f.entry.z)
  for i in range(1,f.walk.size()):
   var a=f.walk[i-1]
   var b=f.walk[i]
   var n=maxi(1,ceili(a.distance_to(b)*5.))
   var last=g.surface_height(a.x,a.y)
   for j in n+1:
    var p=a.lerp(b,float(j)/n)
    var y=g.surface_height(p.x,p.y)
    if absf(y-last)>.16 or mask.get_pixel(floori(p.x)+1024,floori(p.y)+1024).r<.5:ok=false
    last=y
    probe.transform.origin=Vector3(p.x,y+.95,p.y)
    for hit in space.intersect_shape(probe):
     var body=hit.collider
     if not body is StaticBody3D:continue
     var obj=body.shape_owner_get_owner(body.shape_find_owner(hit.shape))
     if obj is CollisionShape3D and obj.shape is BoxShape3D:ok=false
    samples+=1
  if not ok:bad.append(f.center)
 g.check(bad.is_empty(),"unblocked painted gate-to-road paths at all plots "+str(bad))
 var services=g.get_node("Kadavu house connections").get_meta("services")
 g.check(services.size()==g.house_sites.size() and dark.is_empty(),"all houses have a service connection "+str(dark))
 print("FOOTPATHS ",g.frontages.size()," gates, ",samples," collision and terrain samples")

func verify_steps(g):
 # Exercise the real capsule in both directions with the pedestrian gates
 # open. Ignore passing traffic and leave the gate state machine unmodified.
 var actor=g.actor
 var initial=actor.position
 var mask=actor.collision_mask
 actor.collision_mask=1
 for row in g.gates.all:row.block.disabled=true
 await physics_frame
 var count=0
 var failures=[]
 for f in g.frontages:
  if not f.get("regional",false):continue
  var landing=f.center+f.forward*2.51+Vector3.UP*.585
  for uphill in [true,false]:
   count+=1
   actor.position=(f.entry if uphill else landing)+Vector3.UP*.03
   actor.velocity=Vector3.ZERO
   var target=landing if uphill else f.entry
   var reached=false
   for tick in 200:
    var delta=target-actor.position
    if absf(delta.y)<.06 and Vector2(delta.x,delta.z).length()<.11:
     reached=true
     break
    actor.velocity=Vector3(delta.x,0,delta.z).normalized()*2.5+Vector3.DOWN*.64
    actor.move_and_slide()
   if not reached:failures.append(target)
 for row in g.gates.all:row.block.disabled=row.open
 actor.position=initial
 actor.velocity=Vector3.ZERO
 actor.collision_mask=mask
 await physics_frame
 g.check(count==354 and failures.is_empty(),"%d gate and veranda walks, missed %s"%[count,failures])

func verify():
 if not OS.get_cmdline_user_args().has("--test"):
  quit(2)
  return
 seed(82)
 var g=Trial.new()
 root.add_child(g)
 g.set_physics_process(false)
 g.test=true
 g.muted=true
 await physics_frame
 await physics_frame
 preload("res://layout_checks.gd").run(g)
 verify_paths(g)
 await verify_steps(g)
 g.mode="foot"
 g.board.clear()
 var row=null
 for r in g.gates.all:
  if r.home:row=r
 g.check(row!=null and row.open,"home starts open")
 var p=row.plot
 g.pos=p.gate+p.front*.94
 g.actor.position=g.pos
 g.update_prompt()
 g.check(g.active=="Courtyard" and g.prompt=="Close gate","E prompt at home gate")
 print("Gate ",p.gate," occupied ",g.gates._occupied(g,row)," prompt ",g.prompt)
 g.interact()
 for i in 48:g.gates.tick(g,.01667)
 var save=g.gates.snapshot()
 g.check(not row.open and not row.block.disabled and row.progress==0. and save.get(row.id,true)==false,"closing gate blocks entrance and records change")
 g.gates.restore(g,{})
 g.check(row.open and row.block.disabled,"old save open at home")
 g.gates.restore(g,save)
 g.check(not row.open and not row.block.disabled,"closed home survives reload")
 g.update_prompt()
 g.interact()
 for i in 48:g.gates.tick(g,.01667)
 g.check(row.open and row.block.disabled and row.progress==1.,"opening gate clears collision")
 g.actor.position=p.gate
 g.pos=p.gate
 g.update_prompt()
 g.interact()
 g.check(row.open,"cannot close through player")
 g.gates.restore(g,save)
 g.check(row.open,"reload inside gate is safe")
 g.actor.position=p.gate-p.front
 g.pos=g.actor.position
 g.update_prompt()
 g.check(g.active=="Courtyard","inside gate prompt")
 g.interact()
 g.gates.tick(g,.08)
 g.pos=p.gate
 g.actor.position=g.pos
 g.gates.tick(g,.08)
 g.check(row.open,"step into gate reopens")
 var failed=g.failures
 g.ready_to_play=false
 g.free()
 print("Gates ",failed," failures")
 quit(1 if failed else 0)
