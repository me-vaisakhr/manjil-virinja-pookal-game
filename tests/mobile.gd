extends SceneTree
class Sink:
 var data=[]
 func paint(raw):data=JSON.parse_string(raw)
class Loading:
 var labels=[]
 func progress(label,_fraction):labels.append(label)
class Lobby extends "res://lobby.gd":
 func _ready():add_child(story)
 func _draw():pass
 func _process(_dt):pass

func check_warmup(g):
 var overlay=Lobby.new()
 root.add_child(overlay)
 overlay.web_loader=Loading.new()
 paused=true
 var start=g.cam.global_transform
 var person=g.cast[1].root.global_transform
 var tea=g.chaya
 var cups=tea.ml.duplicate()
 var position=g.actor.position
 var m=g.mirrors
 var was_visible=tea.board.visible
 g.distance_lod.safe=true
 await overlay.stage("Starting village life",.99)
 assert(overlay.web_loader.labels.count("Preparing the street")==3)
 assert(m.views.is_empty() and g.cam.global_transform.is_equal_approx(start))
 assert(not tea.busy and not tea.active and tea.ml==cups)
 g.distance_lod.safe=false
 await overlay.stage("Starting village life",.99)
 assert(overlay.web_loader.labels.has("Checking the mirrors"))
 assert(g.cam.global_transform.is_equal_approx(start))
 assert(g.cast[1].root.global_transform.is_equal_approx(person))
 assert(not tea.busy and not tea.active and tea.ml==cups)
 assert(tea.board.visible==was_visible and not tea.stream.visible)
 assert(g.actor.position==position and g.board.is_empty())
 assert(m.views.size()==2 and m.lenses.is_empty() and not m.enabled and m.vehicle==null)
 for i in 2:
  assert(m.views[i].render_target_update_mode==SubViewport.UPDATE_DISABLED)
  assert(m.cameras[i].fov==38.)
 overlay.free()
 paused=false
 print("PASS Recovery primes only the street. Both profiles restore the camera and tea counter.")

func _initialize():
 go.call_deferred()
func go():
 Engine.physics_ticks_per_second=30
 Engine.max_physics_steps_per_frame=2
 var g=load("res://village.tscn").instantiate()
 var l=g.distance_lod
 l.web=true
 l.phone=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await check_warmup(g)
 l.web_budget(g,true)
 assert(g.get_viewport().scaling_3d_scale<1.)
 var hud=g.hud
 var sink=Sink.new()
 hud.touch=true
 hud.phone_ui=sink
 var started_wet=g.swimming.wet
 var start_blend=g.swimming.blend
 g.swimming.wet=true
 g.swimming.blend=1.
 hud.queue_redraw()
 await process_frame
 await process_frame
 assert(sink.data[5]=="swim")
 g.swimming.wet=started_wet
 g.swimming.blend=start_blend
 hud.queue_redraw()
 await process_frame
 await process_frame
 assert(sink.data[5]=="foot")
 print("PASS Touch underwater control appears while swimming and resets on land")
 l.sample(g,110.,5000)
 assert(l.tier==2 and Engine.max_physics_steps_per_frame==1 and Engine.physics_ticks_per_second==24)
 l.select_meshes(g)
 assert(l.full_count>0)
 var auto=l.preferences
 l.preferences={"mode":"custom","adaptive":false,"distance":105.,"scale":82.}
 l.web_budget(g,true)
 l.sample(g,110.,8100)
 assert(l.tier==0 and Engine.physics_ticks_per_second==30 and Engine.max_physics_steps_per_frame==2)
 assert(g.cam.far==105. and is_equal_approx(g.get_viewport().scaling_3d_scale,.82))
 print("PASS Fixed quality restores the physics rate and ignores frame pressure")
 l.preferences=auto
 l.sample(g,110.,8200)
 assert(l.tier==2)
 for i in 12:l.sample(g,19.,9200+1000*i)
 assert(l.tier==0 and Engine.max_physics_steps_per_frame==2 and Engine.physics_ticks_per_second==30)
 print("PASS Frame budget, overload and recovery")
 g.actor.position=g.jeep_art.to_global(Vector3(-1.8,0.,-.3))
 g.pos=g.actor.position
 g.active="Jeep"
 g.interact()
 assert(g.mode=="jeep" and not g.board.is_empty())
 var duration=g.board.duration
 print("duration ",duration)
 hud.queue_redraw()
 await process_frame
 await process_frame
 print("board ",sink.data.slice(3))
 assert("Getting in" in sink.data[4] and sink.data[5]=="boarding")
 var ticks=0
 while not g.board.is_empty() and ticks<200:
  # Simulate sustained 8 fps with one physics step per render.
  l.tier=2
  Engine.max_physics_steps_per_frame=1
  g.boarding_clock=Time.get_ticks_usec()-125000
  g.boarding_pose(1./24.)
  ticks+=1
 print("PASS Jeep boarding after ",ticks," slow frames")
 assert(g.board.is_empty() and ticks<=ceili(duration*8.)+2)
 g.update_prompt()
 hud.queue_redraw()
 await process_frame
 await process_frame
 print("DRIVING ",sink.data.slice(3))
 assert(sink.data[5]=="jeep")
 l.restore_rate()
 quit()
