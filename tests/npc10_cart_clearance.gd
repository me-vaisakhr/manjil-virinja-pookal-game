extends SceneTree
const U=Vector3.UP
const HALF=preload("res://market_haul.gd").HALF
var g
var space
var probe=PhysicsShapeQueryParameters3D.new()
var cover=BoxShape3D.new()
func _initialize():run.call_deferred()
func static_shapes(hit):
 var c=hit.collider
 if not is_instance_valid(c) or not (c is StaticBody3D) or c is AnimatableBody3D:return null
 var owner=c.shape_find_owner(hit.shape)
 var at=c.global_transform*c.shape_owner_get_transform(owner)
 var i=0
 while i<c.shape_owner_get_shape_count(owner)-1 and c.shape_owner_get_shape_index(owner,i)!=hit.shape:i+=1
 var shape=c.shape_owner_get_shape(owner,i)
 if shape is HeightMapShape3D:return null
 if shape is ConcavePolygonShape3D:return null
 var size=shape.size if shape is BoxShape3D else shape.get_debug_mesh().get_aabb().size
 return {"path":str(c.get_path())+"#"+str(hit.shape),"at":at,"size":size,"type":shape.get_class(),"layer":c.collision_layer}
func sample(t,margin):
 cover.size=Vector3(2.*(HALF.x+margin),1.95,2.*(HALF.y+margin))
 probe.transform=t.translated_local(U*1.075)
 var found=[]
 for hit in space.intersect_shape(probe,96):
  var shape=static_shapes(hit)
  if not shape:continue
  var span=shape.at.basis
  var half_y=absf(span.x.y)*shape.size.x*.5+absf(span.y.y)*shape.size.y*.5+absf(span.z.y)*shape.size.z*.5
  var top=shape.at.origin.y+half_y
  if top<=t.origin.y+.08 or shape.size.y<.14 and absf(top-t.origin.y)<.72:continue
  if shape.size.x>5. and shape.size.z>5. and shape.size.y<.5 and absf(top-t.origin.y)<.70:continue
  found.append(shape)
 return found
func record(out,t,d,padding):
 for a in sample(t,padding):
  if not out.has(a.path):out[a.path]=[d,d,t.origin,t.origin,a]
  var row=out[a.path]
  row[1]=d
  row[3]=t.origin
func report(label,out):
 print(label," unique blockers ",out.size())
 for key in out:
  var row=out[key]
  var shape=row[4]
  print(" d ",row[0],"..",row[1]," cart ",row[2]," → ",row[3]," solid ",shape.at.origin," size ",shape.size," yaw ",snappedf(shape.at.basis.get_euler().y,.01)," ",key," layer ",shape.layer)
func inspect_route(path):
 var route=load(path).new()
 route.build(g)
 print("Route length ",route.length)
 var failures=0
 var n=ceili(route.length/.25)
 for margin in [0.,.1,.30]:
  var out={}
  for j in range(n+1):
   var d=minf(route.length,j*.25)
   var t=route.pose(g,d)
   record(out,t,d,margin)
  report("padding "+str(margin),out)
  if margin==0.:failures=out.size()
 print("Checked ",n+1," oriented poses. Static hits ",failures)
 return failures

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.set_process(false)
 await physics_frame
 await physics_frame
 space=g.get_world_3d().direct_space_state
 probe.shape=cover
 probe.collision_mask=1|4
 if not g.market_beat.working:g.market_beat._wake(g)
 await physics_frame
 await physics_frame
 quit(int(inspect_route("res://cart_route.gd")>0))
