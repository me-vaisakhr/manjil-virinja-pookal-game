# Run this on the regular game and the exported pack with --stream-terrain --phone.
extends SceneTree
const Craft=preload("res://craft.gd")
const Coconut=preload("res://coconut_foliage.gd")
const Banana=preload("res://banana_foliage.gd")
const Woods=preload("res://woodland.gd")
var failures=0

func verify(ok,what):
 if ok:print("PASS ",what)
 else:
  failures+=1
  printerr("FAIL ",what)

func _initialize():run.call_deferred()

func channels(b,family):
 var count=0
 var tips=0
 var root=false
 if b.bend.size()!=b.vertices.size() or b.axis.size()!=b.vertices.size():return false
 for i in b.vertices.size():
  var motion=b.bend[i]
  var kind=floori(motion.x)
  if not motion.is_finite() or not b.axis[i].is_finite():return false
  if kind==family:
   if absf(b.axis[i].length()-1.)>.001:return false
   var t=(motion.x-family)*2.
   if t<0. or t>1.001:return false
   if t==0.:root=true
   if motion.y==1.:tips+=1
   count+=1
  elif family==2:
   if kind!=1 or motion.y!=0.:return false
   if b.vertices[i].y<=0. and motion.x!=1.:return false
  elif motion!=Vector2.ZERO:return false
 return count>70 and tips>10 and root

func run():
 var rng=RandomNumberGenerator.new()
 rng.seed=198407
 var b=Craft.new()
 var model=Node3D.new()
 root.add_child(model)
 for far in [false,true]:
  Coconut.build(b,rng,far)
  verify(channels(b,2),"Palm roots, fruit and flexible pinnae, distant = "+str(far))
  var mesh=b.flush(model).mesh
  var arrays=mesh.surface_get_arrays(0)
  verify(arrays[Mesh.ARRAY_TEX_UV].size()==arrays[Mesh.ARRAY_VERTEX].size() and arrays[Mesh.ARRAY_TEX_UV2].size()==arrays[Mesh.ARRAY_VERTEX].size(),"Motion channels reach the renderer")
  verify(b.bend.is_empty() and b.axis.is_empty(),"Next model starts without wind attributes")
  Banana.grow(b,Vector3(12,16,-8),Vector3(12,18,-8),rng,far,not far)
  verify(channels(b,3 if far else 6),"Plantain stalk fixed, edges flexible, distant = "+str(far))
  b.flush(model)
 var start=Vector3(8,6,4)
 Woods.understory(b)
 var pinned=true
 for i in b.vertices.size():
  if b.vertices[i].y<=0. and b.bend[i].x!=5.:pinned=false
 verify(pinned,"Fern roots stay planted")
 b.flush(model)
 Woods.lobe(b,start,Vector3.ONE,Color.GREEN,1.)
 Woods.low_plant(b,0,start.y,.84)
 for i in b.vertices.size():
  if b.vertices[i].y<=start.y and b.bend[i].x!=5.:pinned=false
 verify(pinned,"Bank shrubs use height relative to the bed")
 model.free()

 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 var trees=g.arbor_shader
 var rice=g.grass_shader
 verify(trees.get_shader_parameter("gust_tile")==rice.get_shader_parameter("gust_tile") and g.gust_tile.get_width()==32,"One noise field serves grass and trees")
 g.update_plant_wind(6.75,0.)
 var initial=trees.get_shader_parameter("breeze")
 var at=trees.get_shader_parameter("travel")
 var home=g.pos
 g.pos+=Vector3(156.,0.,-248.)
 g.update_plant_wind(6.75,0.)
 verify(initial==trees.get_shader_parameter("breeze") and at==rice.get_shader_parameter("travel"),"Moving the player leaves the world wind intact")
 g.pos=home
 g.update_plant_wind(6.75,1.)
 verify(initial.length()<trees.get_shader_parameter("breeze").length() and at==trees.get_shader_parameter("travel"),"Storm increases pressure without shifting the wind field")
 g.update_plant_wind(6.8,1.)
 verify(at!=trees.get_shader_parameter("travel"),"Gust moves as time advances")
 for key in ["travel","breeze","clock_s"]:
  verify(trees.get_shader_parameter(key)==rice.get_shader_parameter(key),"Canopy and field agree on "+key)
 # Exercise the real daylight and rain controls, independently of the
 # controlled gust used by the comparison reel.
 g.game_time=12.
 # The long weather cycle has a full storm at 09:10 on day three.
 g.day=3
 g.mins=430.
 g.update_sky()
 g.update_life(.016)
 var calm=rice.get_shader_parameter("breeze")
 g.mins=550.
 g.update_sky()
 g.update_life(.016)
 var wet=trees.get_shader_parameter("breeze")
 verify(g.raining and wet.length()>calm.length() and wet==rice.get_shader_parameter("breeze"),"The village monsoon drives the live vegetation shaders")
 print("Plant wind failures ",failures)
 quit(int(failures!=0))
