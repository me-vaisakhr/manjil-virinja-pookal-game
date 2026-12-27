# godot --headless --script res://tests/foliage.gd
extends SceneTree

const Craft=preload("res://craft.gd")
const Trees=preload("res://woodland.gd")
const Coconut=preload("res://coconut_foliage.gd")
const Banana=preload("res://banana_foliage.gd")
const Paddy=preload("res://paddy.gd")
var problems=0

func check(ok,label):
 if not ok:
  problems+=1
  printerr("FAIL ",label)

func geometry(b,budget,label):
 check(b.indices.size()%3==0 and b.indices.size()<=budget*3 and not b.indices.is_empty(),label+" triangles "+str(b.indices.size()/3)+" exceed "+str(budget))
 check(b.vertices.size()==b.normals.size() and b.colors.size()==b.vertices.size(),label+" attributes")
 for i in b.vertices.size():
  if not b.vertices[i].is_finite() or not b.normals[i].is_finite() or not is_finite(b.colors[i].a):
   check(false,label+" invalid vertex")
   return
 for i in b.indices:
  if i<0 or i>=b.vertices.size():
   check(false,label+" invalid index")
   return

func _initialize():
 var source=RandomNumberGenerator.new()
 var original=RandomNumberGenerator.new()
 # Planting, house sites and the next lot use a common random sequence.
 for seed0 in [19840614,42,98,300]:
  source.seed=seed0
  original.seed=seed0
  for distant in [false,true]:
   var palm=Craft.new()
   Coconut.build(palm,source,distant)
   for i in (220 if distant else 408):original.randf()
   check(source.state==original.state,"palm changed subsequent plots")
   geometry(palm,1136 if distant else 2808,"coconut")
   var plant=Craft.new()
   Banana.grow(plant,Vector3.ZERO,Vector3.UP*2.24,source,distant)
   for i in (96 if distant else 189):original.randf()
   check(source.state==original.state,"plantain changed subsequent plots")
   geometry(plant,184 if distant else 1652,"plantain")
 var woods=Trees.new()
 woods.r.seed=4215
 original.seed=4215
 var crown=Craft.new()
 woods.crown(crown,Vector3.ZERO,1.,1.,Color("62894c"))
 for i in 24:original.randf()
 check(woods.r.state==original.state,"mango fruit sockets changed")
 geometry(crown,1160,"broadleaf")
 var foliage=Craft.new()
 Trees.understory(foliage)
 geometry(foliage,700,"fern")
 var tuft=Craft.new()
 Trees.grass(tuft,Vector3(2,14,3),Vector3(.1,.52,.06),Color.GREEN)
 check(tuft.colors[0].a==0. and tuft.colors[-1].a>tuft.colors[2].a,"blade rooted on raised terrain")
 var rice=Paddy.new()
 var limits=[8,16,24,34,34,34]
 for stage in 6:
  var mesh=rice._rice(stage)
  check(mesh.surface_get_array_index_len(0)<=3*limits[stage],"rice budget at "+str(stage))
 var tile=Trees.CANOPY
 check(tile.has_mipmaps() and tile.get_size()==Vector2i(256,256),"canopy texture")
 var cover=0
 for y in 256:
  for x in 256:
   if tile.get_pixel(x,y).a>.46:cover+=1
 check(cover>32768 and cover<55000,"gaps between leaf sprays")
 print("Foliage failures ",problems)
 quit(int(problems!=0))
