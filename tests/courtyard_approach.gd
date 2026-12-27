extends SceneTree
# Run with an isolated save directory and -- --stream-terrain --phone.
const U=Vector3.UP
var failed=0
func _initialize():run.call_deferred()

func walk(g,target):
 for i in 180:
  var d=target-g.actor.position
  var flat=Vector3(d.x,0.,d.z)
  if flat.length()<.09 and absf(d.y)<.075:return true
  g.actor.velocity=flat.normalized()*2.55-U*.65
  g.actor.move_and_slide()
 printerr("Blocked at ",g.actor.position," towards ",target)
 failed+=1
 return false

func run():
 root.disable_3d=true
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 await process_frame
 g.test=true
 g.arrival.cancel(g)
 g.mode="foot"
 g.actor.collision_mask=1
 g.board.clear()
 var row=g.gates.all.filter(func(r):return not r.open and not r.plot.central and r.plot.style==0)[0]
 g.actor.position=row.plot.gate+row.plot.front*.6-row.plot.right*2.65
 g.pos=g.actor.position
 g.update_prompt()
 if g.active!="Courtyard" or g.prompt!="Open gate":
  printerr("Missing latch alongside front wall ",g.active," ",g.prompt)
  failed+=1
 else:
  g.interact()
  for i in 48:g.gates.tick(g,1./60.)
  if not row.open or not row.block.disabled:failed+=1
 for r in g.gates.all:r.block.disabled=true
 var total=0
 for f in g.frontages:
  if not f.get("regional",false):continue
  var landing=f.center+f.forward*2.58+U*.585
  g.actor.position=f.entry+U*.025
  if g.stream_terrain:g.survey.stream(g)
  await physics_frame
  g.actor.velocity=Vector3.ZERO
  if walk(g,landing):walk(g,f.entry)
  total+=1
 print("Regional gate and stair round trips ",total,", failures ",failed)
 g.ready_to_play=false
 g.free()
 quit(1 if failed or total!=177 else 0)
