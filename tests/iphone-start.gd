extends SceneTree
# Local regression on the exported pack, with no browser or production save.
var failures=0
class LoadSpy:
 var labels=[]
 func progress(label,_fraction):labels.append(label)
class Menu extends "res://lobby.gd":
 func _ready():add_child(story)
 func _draw():pass
 func _process(_dt):pass
func check(value,message):
 if value:print("PASS ",message)
 else:
  failures+=1
  push_error(message)
func _initialize():run.call_deferred()

func check_sampling(g,l):
 # Use an explicit draw counter so host scheduling cannot affect the test.
 l._reset_samples()
 l.last_change=0
 l._sample_window(g,10000,100)
 l._sample_window(g,11000,120)
 check(l.tier==0 and l.late==1,"A single moderate slowdown keeps the street budget")
 l._visibility_changed([],{"hidden":true})
 l._sample_window(g,15000,121)
 check(l.sample_time==0 and l.late==0,"Hidden tabs do not accumulate pressure")
 l._visibility_changed([],{"hidden":false})
 l._sample_window(g,30000,122)
 check(l.tier==0 and l.late==0 and l.stable==0,"Resume establishes a fresh baseline")
 l._sample_window(g,33000,123)
 check(l.tier==2 and g.cam.far==24. and Engine.physics_ticks_per_second==24,"A long visible stall cuts draw distance and physics rate")
 for i in range(1,6):l._sample_window(g,33000+i*1000,123+i*30)
 check(l.tier==2 and l.stable==5,"Five good windows do not restore detail prematurely")
 l._sample_window(g,39000,303)
 check(l.tier==1 and g.cam.far==30. and Engine.physics_ticks_per_second==30,"Six windows at the frame cap restore one tier")
 check(Engine.max_physics_steps_per_frame==1 and Engine.max_fps==30,"Partial recovery retains the single-step cap")
 for i in range(1,7):l._sample_window(g,39000+i*1000,303+i*30)
 check(l.tier==0 and g.cam.far==32. and Engine.max_physics_steps_per_frame==1,"Full recovery keeps the single-step cap")
 l._sample_window(g,48000,483)
 check(l.tier==2,"A foreground window with no completed draws also counts as overload")

func run():
 var g=load("res://village.tscn").instantiate()
 var l=g.distance_lod
 l.web=true
 l.phone=false
 l.safe=true
 l.preferences={"mode":"smooth","scale":60,"distance":32,"shadows":false,"adaptive":true,"fps":false}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 # The game sets its own FPS cap before installing the iPhone profile.
 var previous=[l.previous_cap,l.base_rate,l.base_steps]
 g.set_physics_process(false)
 g.test=true
 check(l.iphone_start and g.ready_to_play and not g.sun.shadow_enabled,"iPhone profile selected before spawn")
 check(Engine.max_fps==30 and Engine.max_physics_steps_per_frame==1,"No initial physics backlog")
 l.tier=0
 l.web_budget(g,false)
 check(is_equal_approx(root.scaling_3d_scale,.6) and g.cam.far==32.,"Initial street budget")
 var overlay=Menu.new()
 root.add_child(overlay)
 overlay.web_loader=LoadSpy.new()
 paused=true
 var scene=g.cam.global_transform
 await overlay.stage("Starting village life",.99)
 check(overlay.web_loader.labels==["Starting village life","Opening the tea shop view"],"Single view with no off-camera prime")
 check(g.cam.global_transform.is_equal_approx(scene) and g.mirrors.views.is_empty() and not g.chaya.busy,"No camera movement, mirrors or dummy tea order")
 overlay.free()
 paused=false
 check_sampling(g,l)
 check(g.cam.far==24. and is_equal_approx(root.scaling_3d_scale,.6),"Sustained pressure narrows range without reallocating the target")
 l.preferences.scale=52
 l.preferences.distance=22
 l.web_budget(g,true)
 check(g.cam.far==22. and is_equal_approx(root.scaling_3d_scale,.52),"Emergency range is smaller than the first attempt")
 check(g.prompt.contains("Rajan"),"First interaction available")
 g.free()
 check([Engine.max_fps,Engine.physics_ticks_per_second,Engine.max_physics_steps_per_frame]==previous,"Leaving the village restores engine settings")
 quit(failures)
