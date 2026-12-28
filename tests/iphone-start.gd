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
 l.tier=2
 l.web_budget(g,true)
 check(g.cam.far==24. and is_equal_approx(root.scaling_3d_scale,.6),"Sustained pressure narrows range without reallocating the target")
 l.preferences.scale=52
 l.preferences.distance=22
 l.web_budget(g,true)
 check(g.cam.far==22. and is_equal_approx(root.scaling_3d_scale,.52),"Emergency range is smaller than the first attempt")
 check(g.prompt.contains("Rajan"),"First interaction available")
 quit(failures)
