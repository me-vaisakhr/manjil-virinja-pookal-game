extends SceneTree
# Inspect the actual skin's transformed endpoints after gameplay poses,
# especially those applied after finish_clothes in the same frame.
const Identity=preload("res://identity.gd")
const Rider=preload("res://rider.gd")
const DT=1./60.
class Trial extends "res://cast.gd":
 var mins=560.
 var chaya=preload("res://chaya.gd").new()
 func surface_height(_x,_z):return 0.
var failures=0
var vertices=0
var triangles=0
var poses=0
var worst={}
var terminal_offset=0.
func _initialize():run.call_deferred()
func check(ok,why):
 if not ok:
  failures+=1
  if failures<12:printerr("FAIL ",why)
func check_topology(m):
 var bodice=m.bodice.mesh.surface_get_arrays(0)
 var fitted=true
 for pos in bodice[Mesh.ARRAY_VERTEX]:
  if not pos.is_finite() or absf(pos.x)>.6 or absf(pos.z)>.6 or pos.y<.6 or pos.y>1.54:
   fitted=false
   break
 check(fitted,"finite torso and in-range trim for "+str(m.profile.seed))
 var surface=m.anatomy.surface
 check(surface.is_visible_in_tree() and surface.get_node(surface.skeleton)==m.anatomy.rig,"skeleton and skin visible")
 var data=surface.mesh.surface_get_arrays(0)
 var v=data[Mesh.ARRAY_VERTEX]
 var indices=data[Mesh.ARRAY_INDEX]
 var normals=data[Mesh.ARRAY_NORMAL]
 var colour=data[Mesh.ARRAY_COLOR]
 vertices+=v.size()
 triangles+=indices.size()/3
 check(v.size()>0 and indices.size()%3==0 and not indices.is_empty(),"indexed triangle surface")
 var valid=true
 for i in v.size():
  valid=valid and v[i].is_finite() and normals[i].is_finite() and absf(normals[i].length()-1.)<.005
  valid=valid and is_finite(colour[i].r) and is_finite(colour[i].g) and is_finite(colour[i].b)
 check(valid,"finite vertex attributes and unit normals")
 for i in range(0,indices.size(),3):
  var a=indices[i]
  var b=indices[i+1]
  var c=indices[i+2]
  if mini(a,mini(b,c))<0 or maxi(a,maxi(b,c))>=v.size():
   check(false,"triangle index out of range")
   break
  if (v[a]-v[b]).cross(v[c]-v[b]).length_squared()<1.e-19:
   check(false,"zero-area triangle")
   break
 # Reconstruct the centre of each terminal skin rim from rendered mesh
 # attributes. The rim may extend a few millimetres under the hand or shoe.
 var weights=data[Mesh.ARRAY_WEIGHTS]
 var bones=data[Mesh.ARRAY_BONES]
 for c in m.anatomy.chains:
  var bottom=INF
  var count=0
  var sum=Vector3.ZERO
  for i in v.size():
   var distal=false
   for k in 4:
    if bones[4*i+k]==c.base+2 and weights[4*i+k]>.999:
     distal=true
     break
   if not distal:continue
   if v[i].y<bottom-.0001:
    bottom=v[i].y
    sum=Vector3.ZERO
    count=0
   if absf(v[i].y-bottom)<.0001:
    sum+=v[i]
    count+=1
  check(count>=3,"distal rim bound to lower bone")
  c.test_rim=sum/maxi(1,count)
func contacts(m,label):
 poses+=1
 var rig=m.anatomy.rig
 var surface=m.anatomy.surface
 for c in m.anatomy.chains:
  var index=m.fore.find(c.lower)
  var arm=index>=0
  var end=m.hands[index] if arm else m.feet[m.knees.find(c.lower)]
  # The skin bind is the inverse rest transform. Locate the solved
  # wrist/ankle relative to that bone and reconstruct it through skinning.
  var rest=rig.get_bone_rest(c.base+2)*end.position
  var local=rig.get_bone_global_pose(c.base+2)*surface.skin.get_bind_pose(c.base+2)*rest
  var delta=surface.to_global(local).distance_to(end.global_position)
  var rim=rig.get_bone_global_pose(c.base+2)*surface.skin.get_bind_pose(c.base+2)*c.test_rim
  var offset=rim.distance_to(local)
  terminal_offset=maxf(terminal_offset,offset)
  check(offset<.025,"terminal skin rim reaches hand/foot")
  worst[label]=maxf(worst.get(label,0.),delta)
  check(local.is_finite() and delta<.0005,label+" skin endpoint mismatch "+str(delta)+" m")
func after_layers(m,label):
 # process_frame fires before Node._process so wait for one complete pass.
 await process_frame
 await process_frame
 contacts(m,label)
func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=360
 var machine=Node3D.new()
 g.add_child(machine)
 machine.position=Vector3(1.,0.,3.)
 machine.rotation.y=.49
 var models=[]
 for i in Identity.CAST.size():
  var p=Identity.preset(i)
  var m=g.person(Vector3(i,0.,0.),p.shirt,p.cloth,p.hair,p.female,-.72,p)
  models.append(m)
  m.pedestrian=true
  check_topology(m)
  for speed in [0.,1.4,3.6]:
   for k in 12:g.pose(m,DT,speed)
   g.finish_clothes(m)
   contacts(m,"gait")
  g.pose(m,DT,0.,2)
  g.rest_lap(m)
  g.finish_clothes(m)
  contacts(m,"seat")
  if i in [0,3,6,7,11,16]:
   for kind in ["bullet","scooter"]:
    for phase in [.41,.7,1.]:
     Rider.place(g,m,machine,kind,phase,3.,-.24,.3,DT)
     contacts(m,"rider")
   g.pose(m,DT,0.)
   g.finish_clothes(m)
   contacts(m,"dismount")
 var clones=[]
 for index in [3,13]:
  var p=Identity.preset(index)
  var origin=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  var copy=preload("res://village_rig.gd").clone(g,origin)
  check_topology(copy)
  check(copy.anatomy.rig!=origin.anatomy.rig and copy.anatomy.rig.get_script()!=null,"independent clone rig")
  var before=origin.anatomy.rig.get_bone_pose(0)
  g.pose(copy,DT,0.,2)
  g.finish_clothes(copy)
  copy.arms[0].rotate_x(.38)
  await after_layers(copy,"clone")
  check(origin.anatomy.rig.get_bone_pose(0)==before,"clone cannot animate source")
  clones.append(copy)
 var rain=preload("res://rain_reaction.gd").new()
 var diner=models[0]
 g.pose(diner,DT,0.)
 g.finish_clothes(diner)
 rain._shield(g,diner,.85,1.)
 await after_layers(diner,"shield")
 rain.clear_pose()
 await after_layers(diner,"release")
 var swimming=preload("res://swimming.gd").new()
 swimming.air=swimming.duration*.62
 swimming.vault=true
 var pupil=models[13]
 g.pose(pupil,DT,0.)
 g.finish_clothes(pupil)
 swimming.airborne(pupil)
 await after_layers(pupil,"jump")
 var meal=preload("res://dining.gd").new()
 var food=preload("res://refreshments.gd").new()
 for id in ["chaya","banana"]:
  var model=food.make(g,id)
  model.global_transform=Transform3D(diner.root.global_basis,diner.root.to_global(Vector3(0.,.324,-.43)))
  check(meal.begin(g,diner,model,id,true),id+" starts")
  for delta in [.58,.6,.5]:
   g.pose(diner,DT,0.,2)
   meal.tick(g,delta)
   await after_layers(diner,id)
  meal.cancel()
  model.free()
 print("H2 revised ",models.size()," identities, ",vertices," vertices, ",triangles," triangles, ",poses," poses. Max skin endpoint errors in metres ",worst,", max terminal rim offset ",terminal_offset,", failures ",failures)
 g.free()
 quit(int(failures>0))
