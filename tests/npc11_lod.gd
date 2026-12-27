extends SceneTree
# Split portrait meshes and hand targets must always switch in pairs.
# Exercise the shared path on generated adults, pupils and duplicated rigs.
const ID=preload("res://identity.gd")
const Rig=preload("res://village_rig.gd")
const Budget=preload("res://crowd_lod.gd")
const DT=1./60.
class Trial extends "res://cast.gd":
 var cam=Camera3D.new()
 var hero
 var distance_lod={"safe":false,"phone":true,"tier":0}

var errors=0
var checks=0
func _initialize():run.call_deferred()
func check(ok,reason):
 checks+=1
 if ok:return
 if errors<12:printerr("FAIL ",reason)
 errors+=1

func validate(m,limit):
 var face=m.head.get_node("Portrait")
 var low=m.head.get_node("DistantPortrait")
 check(is_equal_approx(face.visibility_range_end,limit) and is_equal_approx(low.visibility_range_begin,limit),"distance boundary")
 check(face.transform==low.transform and face.custom_aabb==low.custom_aabb,"head pop")
 var count=low.mesh.surface_get_array_index_len(0)
 check(count>0 and count<(.1 if limit==7.5 else .20)*face.mesh.surface_get_array_index_len(0),"portrait budget")
 check(face.mesh.get_blend_shape_count()>0,"face controls missing")
 for child in face.find_children("*","MeshInstance3D",true,false):
  check(child.visibility_range_end==limit,"orphan face part")
  var centre=child.to_global(child.custom_aabb.get_center())
  check(centre.distance_to(low.to_global(low.custom_aabb.get_center()))<.001,"unaligned portrait part")
 if m.profile.hair!=9:
  check(m.head.get_node("Hair").visibility_range_end==limit,"hair outlives portrait")
 for h in m.hands:
  var proxy=h.get_node("DistantHand")
  check(h.visibility_range_end==limit and proxy.visibility_range_begin==limit,"hand range")
  check(h.mesh.get_blend_shape_count()==2,"hand controls missing")
  check(proxy.custom_aabb==h.get_aabb(),"hand bounds")
  h.hide()
  check(not proxy.is_visible_in_tree(),"distance grip still showing")
  h.show()

func samples(g,m,z,away=false):
 g.cam.position=Vector3(0.,1.,z)
 g.cam.look_at(g.cam.position+Vector3.BACK if away else Vector3.UP)
 m.detail_debt=0.
 var n=0
 var elapsed=0.
 for i in 60:
  var t=Budget.detail_step(g,m,DT)
  if t>0.:
   n+=1
   elapsed+=t
 check(absf(elapsed+m.detail_debt-1.)<.005,"missing elapsed time")
 return n

func run():
 var g=Trial.new()
 root.add_child(g)
 g.add_child(g.cam)
 g.cam.current=true
 g.rng.seed=200
 for i in 20:
  var p=ID.preset(i)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,.36*i,p)
  validate(m,8.5)
  if i==0:g.hero=m
  if i==14:
   var clone=Rig.clone(g,m)
   validate(clone,8.5)
   check(clone.head!=m.head and clone.head.get_node("DistantPortrait").mesh==m.head.get_node("DistantPortrait").mesh,"shared school geometry")
 var model=g.cast[2]
 var near=samples(g,model,5.)
 var middle=samples(g,model,16.)
 var behind=samples(g,model,16.,true)
 g.distance_lod.tier=2
 var slow=samples(g,model,16.)
 check(near==60 and middle==15 and behind==5 and slow==10,"cosmetic rates")
 print("Secondary poses in 60 steps, near / mid / behind / adaptive ",[near,middle,behind,slow])
 check(samples(g,g.hero,30.,true)==60,"player throttled")
 for key in ["ride_active","passing_ack","street_exchange","chat_point","replying"]:
  model[key]=true
  check(samples(g,model,18.,true)==60,"missed "+key)
  model.erase(key)
 for safe in [false,true]:
  g.distance_lod.safe=safe
  g.distance_lod.phone=false
  validate(g.person(Vector3.ZERO,Color.WHITE,Color.RED),7.5 if safe else 14.)
 g.distance_lod.safe=true
 for i in 20:
  var p=ID.preset(i)
  validate(g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,.22*i,p),7.5)
 print("Crowd mesh checks ",checks," failures ",errors)
 quit(int(errors>0))
