# Run against the native scene or the streamed pack with --stream-terrain --phone.
extends SceneTree
const Finish=preload("res://building_finish.gd")
var failures=0

func check(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  printerr("FAIL ",label)

# Craft stores triangles clockwise. Check the actual tagged roof faces after
# batching, since an unrelated trim or wall can otherwise overwrite their UVs.
func valid_roof(mesh):
 if not mesh or mesh.get_surface_count()!=1:return false
 var data=mesh.surface_get_arrays(0)
 var pos=data[Mesh.ARRAY_VERTEX]
 var tag=data[Mesh.ARRAY_TEX_UV2]
 var uv=data[Mesh.ARRAY_TEX_UV]
 var normal=data[Mesh.ARRAY_NORMAL]
 var ix=data[Mesh.ARRAY_INDEX]
 if not tag or not uv or not normal or not ix:return false
 var area=0.
 for i in range(0,ix.size(),3):
  var a=ix[i]
  var b=ix[i+2]
  var d=ix[i+1]
  if tag[a].x!=Finish.TILE:
   if tag[b].x==Finish.TILE or tag[d].x==Finish.TILE:return false
   continue
  if tag[b].x!=Finish.TILE or tag[d].x!=Finish.TILE:return false
  var ab=pos[b]-pos[a]
  var ad=pos[d]-pos[a]
  var face=ab.cross(ad)
  var span=(uv[b]-uv[a]).cross(uv[d]-uv[a])
  if face.y<=0. or span<=0.:return false
  # U must run to the right along the eave so V runs uphill.
  var across=ab*(uv[d].y-uv[a].y)-ad*(uv[b].y-uv[a].y)
  if across.normalized().dot(Vector3.UP.cross(face).normalized())<.99:return false
  # One repeat is eight pans by six courses, roughly 3.7 square metres.
  var scale=face.length()/span
  if not is_finite(scale) or scale<3. or scale>4.5:return false
  for k in [a,b,d]:
   if face.normalized().dot(normal[k])<.99:return false
  area+=face.length()*.5
 return area>1.

# Check every triangle because a single incorrectly tagged fastener
# interpolates a spurious material across an entire steel or timber face.
func kinds(mesh):
 var arrays=mesh.surface_get_arrays(0)
 var tag=arrays[Mesh.ARRAY_TEX_UV2]
 var uv=arrays[Mesh.ARRAY_TEX_UV]
 var index=arrays[Mesh.ARRAY_INDEX]
 var found={}
 if tag==null or uv==null:return found
 for i in range(0,index.size(),3):
  var kind=roundi(tag[index[i]].x)
  for j in 3:
   var k=index[i+j]
   if roundi(tag[k].x)!=kind or not uv[k].is_finite():return {}
   if kind==Finish.IRON and uv[k].length_squared()<.0000001:return {}
  found[kind]=true
 return found

func weathering(g,c):
 var mat=g.architecture
 var gates=preload("res://courtyard_gates.gd").new()
 for style in 4:
  for inner in [false,true]:
   var mesh=gates._model(g,style,inner)
   var tags=kinds(mesh)
   check(mesh.surface_get_material(0)==mat and tags.has(Finish.IRON) and tags.has(Finish.BRASS) and tags.has(Finish.TEAK)==(style in [1,2]),"Gate timber, brass and iron stay separate on %d / %s"%[style,inner])
 var shops=preload("res://bazaar.gd").new()
 for metal in [true,false]:
  shops._roof(Color.WHITE,false,metal)
  var roof=kinds(shops.c.flush(g).mesh)
  check(roof.has(Finish.SHEET)==metal and roof.has(Finish.TILE)!=metal and roof.has(Finish.RIDGE)!=metal,"Garage sheet and shop clay have distinct finishes, garage "+str(metal))
 preload("res://house_rooms.gd").carve_door(c,true)
 var lip=0.
 var channel=0.
 for uv in c.axis:
  if uv.x==Finish.TEAK:
   lip=maxf(lip,uv.y)
   channel=minf(channel,uv.y)
 check(lip>.7 and channel<-.7,"Routed panels separate the convex lip and concave recess")
 var door=kinds(c.flush(g).mesh)
 check(door.has(Finish.BRASS) and door.has(Finish.IRON) and door.has(Finish.TEAK),"Door hardware stays separate from panels")
 preload("res://house_windows.gd").shell(c,Color.WHITE,true)
 var reveal_count=0
 var interior=0
 for i in c.vertices.size():
  if c.axis[i].x!=Finish.LIME:continue
  if c.bend[i]!=Vector2.ZERO:reveal_count+=1
  elif c.normals[i]==Vector3.FORWARD:interior+=1
 check(reveal_count==6*5*4 and interior>0,"Six windows have runoff coordinates only on outside plaster")
 check(kinds(c.flush(g).mesh).has(Finish.IRON),"Window bars have edge coordinates")
 var rotation=Basis(Vector3.UP,.75)
 Finish.board(c,Vector3(.21,.14,0),Vector3(1.53,.08,.17),Color.WHITE,rotation)
 check(c.bend[0].is_equal_approx(Vector2(-.765,-.04)) and c.bend[2].is_equal_approx(-c.bend[0]),"Wear uses physical distance on a rotated rail")
 g.mins=959.
 g.update_sky()
 g.monsoon.collect(g.weather_amount,7.)
 g.update_life(.016)
 check(mat.get_shader_parameter("storm")>.9 and mat.get_shader_parameter("damp")>.65,"Exposed surfaces and rising damp respond to rain")
 g.mins=990.
 g.update_sky()
 g.monsoon.collect(g.weather_amount,5.)
 g.update_life(.016)
 check(mat.get_shader_parameter("storm")<.01 and mat.get_shader_parameter("damp")>.5,"Masonry retains damp after a shower")
 g.monsoon.collect(0.,170.)
 g.update_life(.016)
 check(mat.get_shader_parameter("damp")==0.,"Masonry dries with the ground")

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 var mat=g.architecture
 for key in ["clay","finish","patina_map"]:
  var tex=mat.get_shader_parameter(key)
  var img=tex.get_image() if tex else null
  var side=512 if key=="clay" else 256
  check(img and img.get_size()==Vector2i(side,side) and img.get_format()==Image.FORMAT_RGBA8 and img.get_mipmap_count()==roundi(log(side)/log(2.)),key+" has a complete linear mip chain")
 for mode in [0,1,2]:
  g.set_relief_mode(mode)
  check(mat.get_shader_parameter("relief_mode")==mode,"Building detail follows relief mode "+str(mode))

 var home
 var school
 var outer
 var home_index=g.VILLAGE_PLAN.find_custom(func(q):return q.back()=="HOME")
 for child in g.get_children():
  if child is MeshInstance3D and child.material_override==mat and child.position.is_equal_approx(g.house_sites[home_index]):
   home=child.mesh
 for child in g.get_node("Kadavu school • classroom wing").get_children():
  if child is MeshInstance3D and child.material_override==mat:school=child.mesh
 for child in g.get_node("Outlying villages").get_children():
  if child is MultiMeshInstance3D and child.get_meta("scenery_kind","")=="0":
   outer=child.multimesh.mesh
   break
 var shop=g.get_node_or_null("West Bazaar/Grocery/Counter and tiled eaves")
 check(valid_roof(home),"Village home retains outward tile normals and consistent course scale")
 check(valid_roof(school),"School retains outward tile normals and consistent course scale")
 check(outer and outer.surface_get_material(0)==mat and valid_roof(outer),"Instanced homes retain the shared tiled material")
 check(shop and shop.material_override==mat and valid_roof(shop.mesh),"Shop gables retain the shared tiled material")

 var station=false
 for child in g.incidents.station.base.get_children():
  if child is MeshInstance3D and child.material_override==mat and valid_roof(child.mesh):station=true
 check(station,"Police station side pitches share village materials")

 for site in g.feast.sites:
  var shell=site.get_node("Limewash" if site.has_node("Limewash") else "Structure")
  check(shell.material_override==mat and valid_roof(shell.mesh),site.name+" shares the tiled roof finish")

 var c=preload("res://craft.gd").new()
 preload("res://tiled_roof.gd").hip(c,Vector3.UP*3.145,5.,4.1,2.5,1.785,Color.WHITE)
 check(c.indices.size()/3<2200 and c.indices.size()>0,"Regular hip roof stays below 2,200 triangles")
 weathering(g,preload("res://craft.gd").new())
 print("Building failures ",failures)
 quit(int(failures!=0))
