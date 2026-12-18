extends SceneTree
# Run as a standalone test with -- --test, without reading or saving player progress.
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass
 func run_checks():pass

func _initialize():call_deferred("verify")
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
