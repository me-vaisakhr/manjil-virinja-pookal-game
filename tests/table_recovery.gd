extends SceneTree
# Run the exported pack with -- --safe-gpu --restore-table --stream-terrain.
func _initialize():go.call_deferred()
func go():
 var g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 lod.safe=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.day=2
 g.mins=965.
 g.cash=50
 g.stamina=18.
 g.mode="foot"
 g.flags={}
 g.jobs={}
 g.help=false
 g.show_map=false
 g.frozen=false
 g.dialogue=""
 g.wardrobe=null
 g.playback.opened=false
 g.board={}
 g.hailed=null
 g.passengers.chosen=null
 for w in g.routines.regulars:w.service=""
 g.tea_service.customer=null
 g.cast[1].root.show()
 g.shops.tick(g)
 g.chaya.cancel(g)
 g.waiter.reset(g)
 var c=g.cafe
 var steps=load("res://cafe_checks.gd").new()
 steps.g=g
 steps.c=c
 c.sync_stock(g)
 var outdoor=g.cam.far
 var selected=g.cafe_layout.seats[4]
 g.leave_vehicle(selected.approach)
 g.update_prompt()
 steps.key(KEY_E)
 g.check(steps.until("ask",15.) and c.table==selected,"Rajan comes to the chosen window bench")
 if not c.menu.active:
  quit(1)
  return
 steps.select("puttu")
 for i in 720:
  steps.frame()
  if c.watching(g):break
 g.check(c.watching(g) and g.cam.far<20.,"The kitchen cutaway limits distant geometry")
 g.check(steps.until("served") and c.seated and c.customer.id=="puttu","The full cooking sequence serves puttu at the bench")
 if c.phase!="served":
  quit(1)
  return
 steps.watch(1.)
 g.check(c.customer.model.position.distance_to(c.table.plate)<.018 and g.cam.far<outdoor,"Plate and camera at the chosen table")
 g.check(g.flags.get(c.TABLE_SAVE)=="puttu" and g.cash==50,"Served plate recorded without payment")
 var tray=g.waiter.tray_mesh
 var path="user://test-table-"+str(OS.get_process_id())+".json"
 g.save_game(path)
 steps.key(KEY_ESCAPE)
 steps.watch(1.2)
 await process_frame
 g.check(g.cam.far==outdoor and not c.locked() and not g.flags.has(c.TABLE_SAVE),"Leaving clears the reservation and restores the view")
 g.load_game(path)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 c.setup(g)
 steps.watch(.25)
 g.check(c.phase=="served" and c.seated and c.customer.id=="puttu" and g.cash==50 and c.table==selected,"Graphics retry restores the unpaid meal at its original bench")
 if c.phase!="served":
  quit(1)
  return
 g.check(c.customer.model.position.distance_to(c.table.plate)<.018 and c.customer.model.get_node("Curries").visible and g.waiter.served.size()==1 and g.waiter.served[0][1].mesh==tray,"One tray, with the full curry and puttu")
 steps.key(KEY_V)
 steps.watch(.55)
 g.check(g.cam.global_transform.is_finite() and g.cam.far<outdoor,"Alternate bench camera stays bounded")
 steps.key(KEY_E)
 steps.watch(.75)
 g.check(g.flags.has(c.TABLE_SAVE) and g.cash==50,"No charge for an interrupted bite")
 g.check(steps.until("more") and g.cash==47 and g.stamina==74. and not g.flags.has(c.TABLE_SAVE),"One payment and one energy reward on completion")
 steps.key(KEY_ESCAPE)
 steps.watch(1.2)
 await process_frame
 steps.watch(.25)
 g.check(g.waiter.served.is_empty() and g.waiter.kitchen.cooling.is_empty() and g.cam.far==outdoor,"Tray, steam and view clear after leaving")
 quit(1 if g.failures else 0)
