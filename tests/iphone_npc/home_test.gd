# Compare staged templates to the original full builder without changing
# saved schedules or the surrounding random stream.
extends SceneTree
const Family=preload("res://family_cast.gd")
var g
var ok=true

func _initialize():run.call_deferred()

func check(condition,message):
 if not condition:
  ok=false
  push_error(message)

func shape(node):
 var row=[node.get_class(),node.get_child_count()]
 if node is MeshInstance3D and node.mesh:
  row.append(node.mesh.get_surface_count())
  row.append(node.mesh.get_aabb())
  if node.mesh is ArrayMesh:
   row.append(node.mesh.get_blend_shape_count())
   for i in node.mesh.get_surface_count():
    row.append(node.mesh.surface_get_array_len(i))
 for child in node.get_children():row.append(shape(child))
 return row

func difference(a,b,path="root"):
 if a is Array and b is Array:
  if a.size()!=b.size():return path+" size "+str(a.size())+" vs "+str(b.size())
  for i in a.size():
   var d=difference(a[i],b[i],path+"/"+str(i))
   if d!="":return d
  return ""
 return "" if a==b else path+" "+str(a)+" vs "+str(b)

func run():
 root.size=Vector2i(725,331)
 g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 g.distance_lod.safe=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 if g.lab_trace:g.lab_trace.set_physics_process(false)
 check(g.households.cast.phone_staged,"HOME flag not enabled")
 var staged=Family.new()
 staged.phone_staged=true
 var original=Family.new()
 var people=[]
 var styles={}
 for h in g.households.families:
  for a in h.family:
   if a.child:continue
   var key=staged.key_for(a)
   if not styles.has(key):
    styles[key]=true
    people.append(a)
 # Exercise every distinct adult style, not just a single household.
 var largest=0
 var original_largest=0
 for a in people:
  var key=staged.key_for(a)
  var seed=g.rng.state
  var batch=g.b
  var cast_count=g.cast.size()
  var t=Time.get_ticks_usec()
  var expected=original._template(g,a)
  original_largest=maxi(original_largest,Time.get_ticks_usec()-t)
  var n=0
  while not staged.templates.has(key) and n<24:
   await process_frame
   var before=staged.stage_parts
   staged.request(a,0.)
   staged.stage_tick(g)
   staged.stage_tick(g)
   n+=1
   check(staged.stage_parts==before+1,"Expected exactly one stage per process frame")
   check(g.rng.state==seed and g.b==batch and g.cast.size()==cast_count,"Builder state or RNG escaped")
   if not staged.pending.is_empty():check(not staged.pending.m.root.visible,"Partial rig visible")
  check(staged.templates.has(key),"Adult style not completed")
  if not staged.templates.has(key):break
  var actual=staged.templates[key]
  check(actual.profile==expected.profile and actual.phase==expected.phase,"Identity or animation phase changed")
  var diff=difference(shape(actual.root),shape(expected.root))
  check(diff=="","Hierarchy, geometry counts or bounds differ: "+diff)
  check(not actual.root.visible,"Template visible")
  check(staged.request(a,0.),"Cached style requested another job")
  var copy=a.duplicate()
  copy.m=null
  staged.build(g,copy)
  check(copy.m.root.visible and copy.m.root!=actual.root and copy.m.has("anatomy"),"No fully usable clone")
  check(copy.m.profile.seed==actual.profile.seed+a.seed,"Clone identity wrong")
  check(copy.m.hands[0]!=actual.hands[0],"Clone joint shared")
  copy.m.root.queue_free()
  expected.root.queue_free()
  largest=maxi(largest,staged.stage_peak_us)
  staged.stage_peak_us=0
 # Synchronous urgent caller keeps the original immediate contract.
 var urgent=Family.new()
 urgent.phone_staged=true
 var a=people[0]
 await process_frame
 urgent.request(a,0.)
 urgent.stage_tick(g)
 var copy=a.duplicate()
 copy.m=null
 urgent.build(g,copy)
 check(urgent.pending.is_empty() and urgent.stage_sync==1 and urgent.stage_builds==1 and copy.m.root.visible,"Urgent build did not finish the existing template")
 print("HOME styles=",people.size()," staged steps=",staged.stage_parts," staged largest us=",largest," synchronous largest us=",original_largest," passed=",ok)
 quit(0 if ok else 1)
