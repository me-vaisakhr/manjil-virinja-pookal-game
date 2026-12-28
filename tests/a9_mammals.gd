extends SceneTree
class Field extends "res://living.gd":
 var fauna=preload("res://fauna.gd").new()
 var day=1
 var mins=700.
 var cam=Camera3D.new()
 func surface_height(_x,_z):return 0.

var lod=preload("res://animal_mammal_lod.gd").new()
var passed=0
var errors=0

func check(ok,msg):
 if ok:passed+=1
 else:
  printerr("FAIL ",msg)
  errors+=1

func count(node):
 var result=Vector2i.ZERO
 if node is MeshInstance3D and node.layers and node.is_visible_in_tree():
  for i in node.mesh.get_surface_count():
   result+=Vector2i(1,node.mesh.surface_get_array_index_len(i)/3)
 for child in node.get_children():result+=count(child)
 return result

func _initialize():run.call_deferred()
func run():
 var g=Field.new()
 root.add_child(g)
 g.add_child(g.cam)
 g.cam.position=Vector3.BACK*40.
 g.dog_home=Vector3.ZERO
 g.village_dog.make(g)
 g.fauna.setup(g)
 g.fauna.family(g)
 var dog=g.village_dog.rig
 var subjects=[dog.root]
 dog.pose(g,1./60.,.5,0.,"stand",0.,0.,false)
 for r in g.fauna.herd:
  subjects.append(r.root)
  r.root.position=Vector3.ZERO
  g.fauna.pose(g,r,.02)
 var hi=[]
 var total=Vector2i.ZERO
 for n in subjects:
  hi.append(count(n))
  total+=hi.back()
 var start=Time.get_ticks_usec()
 for frame in subjects.size():
  lod.update(g,440.)
  check(lod.entries.size()==frame+1,"staggered build")
 print("First setup ",Time.get_ticks_usec()-start," us")
 var small=Vector2i.ZERO
 for i in subjects.size():
  var n=subjects[i]
  var lo=count(n)
  small+=lo
  print(n.name," submissions / triangles ",hi[i]," -> ",lo)
  check(lod.is_far(n) and lo.x>0 and lo.x<=2,"batched "+str(i))
  check(lo.y>0 and lo.y*2<hi[i].y,"bounded triangles "+str(i))
  var e=lod.entries[n]
  for b in e.joints.size():
   var expected=e.joints[b].global_transform
   var actual=n.global_transform*e.skeleton.get_bone_global_pose(b)
   check(actual.is_equal_approx(expected),"joint "+str(b)+" of "+str(i))
 print("Combined surfaces / triangles ",total," -> ",small)
 var proxy=lod.entries[dog.root].proxy
 g.cam.position.z=7.9
 lod.update(g,440.)
 check(lod.is_far(dog.root),"hold far near lower boundary")
 lod.update(g,560.)
 check(not lod.is_far(dog.root),"narrow lens improves near detail")
 lod.update(g,440.)
 check(not lod.is_far(dog.root),"hold near through dead band")
 g.cam.position.z=40.
 g.fauna.handling=g.fauna.herd[0]
 g.village_dog.petting=true
 lod.update(g,440.)
 check(not lod.is_far(dog.root) and not lod.is_far(subjects[1]),"visits keep all details")
 # A joint can change while its proxy is hidden. It must already match
 # on the first distant draw, even without a new simulation step.
 var pose=lod.entries[dog.root]
 var bone=pose.joints.find(dog.legs[2].paw)
 dog.legs[2].paw.position.y+=.08
 g.fauna.handling={}
 g.village_dog.petting=false
 lod.update(g,440.)
 check(lod.entries[dog.root].proxy==proxy and proxy.visible,"reuse")
 check(pose.skeleton.get_bone_pose(bone).is_equal_approx(dog.legs[2].paw.transform),"first frame after a visit")
 dog.legs[2].paw.position.y-=.08
 dog.pose(g,.04,1.,2.,"run",.13,0.,false)
 lod.update(g,440.)
 check((dog.root.global_transform*pose.skeleton.get_bone_global_pose(bone)).is_equal_approx(dog.legs[2].paw.global_transform),"live planted paw")
 start=Time.get_ticks_usec()
 for i in 120:lod.update(g,440.)
 print("Mean update ",(Time.get_ticks_usec()-start)/120.," us")
 var pup=g.fauna.herd.back().dog
 var puppy=lod.entries[pup.root].proxy.mesh
 g.day=15
 g.fauna.grow(g,1)
 lod.update(g,440.)
 check(lod.entries[pup.root].proxy.mesh!=puppy,"older puppy ears refitted")
 g.day=1
 g.fauna.grow(g,1)
 lod.update(g,440.)
 g.cam.position.z=.47
 lod.update(g,440.)
 for i in subjects.size():check(count(subjects[i])==hi[i],"restore "+str(i))
 print("A9 mammals ",passed," passed, ",errors," failed")
 quit(1 if errors else 0)
