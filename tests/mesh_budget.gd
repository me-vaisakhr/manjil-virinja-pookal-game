extends SceneTree

const Batch=preload("res://craft.gd")
const Original=preload("res://original_craft.gd")

# Compare triangles including winding and normals. The old caps also
# submitted a second triangle with two identical corners.
func visible_indices(b):
 var ids=PackedInt32Array()
 for k in range(0,b.indices.size(),3):
  var a=b.vertices[b.indices[k]]
  var c=b.vertices[b.indices[k+1]]
  var d=b.vertices[b.indices[k+2]]
  if a==c or c==d or a==d:continue
  ids.append_array(b.indices.slice(k,k+3))
 return ids

func _initialize():
 for smooth in [false,true]:
  # Flat and smooth shells keep both poles and all the original vertices.
  # Each end band needs one triangle per slice, each inner band needs two.
  var egg=Batch.new()
  egg.anatomical=smooth
  egg.egg(Vector3.ZERO,Vector3.ONE,Color.WHITE,9,5)
  assert(egg.indices.size()==2*9*4*3)
  assert(egg.vertices.size()==(60 if smooth else 180))
  var old=Original.new()
  var next=Batch.new()
  for b in [old,next]:
   b.anatomical=smooth
   b.box(Vector3.ZERO,Vector3.ONE,Color.GREEN)
   b.rod(Vector3(.1,.2,.3),Vector3(.2,.1,-.6),.06,Color.RED,.035,12)
   b.rod(Vector3.ZERO,Vector3.UP,.1,Color.BLUE,0.,9)
   b.egg(Vector3(.01,.08,.11),Vector3(.2,.5,.7),Color.YELLOW,17,11)
   b.ring(Vector3.ZERO,Vector3.UP,Vector3.RIGHT,.5,.01,Color.BROWN)
  var before=visible_indices(old)
  var after=visible_indices(next)
  assert(before.size()==after.size())
  for i in before.size():
   var a=before[i]
   var b=after[i]
   assert(old.vertices[a].distance_to(next.vertices[b])<.00001)
   assert(old.normals[a].distance_to(next.normals[b])<.0001)
   assert(old.colors[a]==next.colors[b])
  assert(next.vertices.size()<old.vertices.size()*(.62 if smooth else .8))
  print("PASS matching triangles and lighting. Vertices ",old.vertices.size()," -> ",next.vertices.size())
 quit()
