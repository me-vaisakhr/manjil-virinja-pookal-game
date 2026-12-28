extends SceneTree
func _initialize():run.call_deferred()
func run():
 var g=load("res://village.tscn").instantiate()
 if FileAccess.file_exists(g.SAVE):
  push_error("Run with a clean isolated HOME.")
  quit(1)
  return
 var path=ProjectSettings.globalize_path(g.SAVE)
 var f=FileAccess.open(path,FileAccess.WRITE)
 f.store_string(JSON.stringify({"x":-65.,"z":7.,"bike_x":-3.,"bike_z":7.,"jobs":{},"flags":{},"cash":57,"mins":630,"stock":{"thread":1}}))
 f.close()
 g.distance_lod.web=true
 g.distance_lod.safe=true
 g.distance_lod.phone=false
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.test=true
 var s=g.bazaar.sites.watches
 var id=g.bazaar.nearby(g.pos)
 var ok=id=="watches" and s.has("keeper") and s.keeper.root.is_visible_in_tree() and s.display.is_visible_in_tree() and s.open and g.cash==57 and g.stock.get("thread")==1 and g.bazaar.clock_hands.size()==6
 print("RESUME ",g.pos," ",id," ",g.mins," ",g.stock, " ",g.cash," ",s.part," ",g.prompt," ",ok)
 g.interact()
 print("INTERACT ",g.inspection.active," ",g.inspection.shop," ",g.dialogue, " ", g.active)
 ok=ok and g.inspection.active and g.inspection.shop=="watches" and g.cash==57
 DirAccess.remove_absolute(path)
 quit(0 if ok else 1)
