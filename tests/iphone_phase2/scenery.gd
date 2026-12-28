# Synthetic cells deliberately separate the camera, batch anchor and visible
# mesh. Run both with and without --lab-world in the packed game.
extends SceneTree
class Field extends Node3D:
 var lab_scenery
 var mirrors={"enabled":false,"cameras":[]}

var errors=0
func check(ok,reason):
 if not ok:
  errors+=1
  printerr("FAIL ",reason)

func _initialize():run.call_deferred()
func run():
 var on=OS.get_cmdline_user_args().has("--lab-world")
 root.size=Vector2i(725,331)
 var g=Field.new()
 root.add_child(g)
 var cam=Camera3D.new()
 g.add_child(cam)
 cam.fov=70.
 cam.far=24.
 var s=load("res://scenery.gd").new()
 s.world=g
 s.root=Node3D.new()
 g.add_child(s.root)
 var shape=BoxMesh.new()
 for key in [0,1,2,3,"tree","banana","palm","grass","pole","board","fern","meter","veranda step"]:
  s.meshes[key]=shape
 for key in [0,1,2,3,"tree","banana"]:s._place(key,Vector3(820,0,480))
 s.orchards.palm.append(Vector2(580,-20))
 var radius=s._reach(cam)
 check(radius>cam.far*1.5,"wide screen reach")
 var corner=cam.project_position(Vector2(720,10),23.5)
 s._place("grass",corner,.3,1.4)
 s._place("grass",corner+Vector3.RIGHT,.4,.8)
 s._place("palm",Vector3(580,0,-20))
 s._place("board",Vector3(radius+12.,0.,0.),PI/4.,20.)
 s._place("meter",Vector3(radius+16.,0.,0.))
 s._place("veranda step",Vector3(radius+11.,0.,0.))
 s._place("fern",Vector3(radius+19.,0.,0.))
 s._place("pole",Vector3(160,0,0))
 s._flush()
 s.world=null
 check(s.root.get_meta("orchards").palm[0]==Vector2(580,-20),"orchard survey remains available")
 check(s.batches.is_empty(),"survey temporary batches released")
 check(s.root.get_child_count()==(6 if on else 13),"occluders remain eager")
 if on:
  check(g.lab_scenery==s and s.lab_total==7,"game retains descriptor owner")
  var by_key={}
  for row in s.lab_rows:by_key[row.key]=row
  s.stream(cam)
  var grass=by_key.grass.node
  check(grass!=null and grass.multimesh.instance_count==2,"wide screen corner with two plants")
  check(grass.position+by_key.grass.poses[0].origin==corner or (grass.position+by_key.grass.poses[0].origin).is_equal_approx(corner),"survey origin preserved")
  check(grass.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"grass shadow preserved")
  check(by_key.board.node!=null,"rotated and scaled mesh reaches the camera range")
  check(s.lab_active==3 and s.lab_queue.size()==2,"one optional batch per tick")
  check(by_key["veranda step"].node!=null,"nearest optional batch first")
  s.stream(cam)
  s.stream(cam)
  check(s.lab_active==5 and s.lab_queue.is_empty(),"pending batches drain while still")
  check(by_key.fern.node.visibility_range_end==84.,"fern visibility range preserved")
  var held=by_key.fern.node
  cam.position.x=-7.
  s.stream(cam)
  check(held==by_key.fern.node,"retention margin")
  cam.position.x=580.
  s.stream(cam)
  check(s.lab_active==1 and by_key.palm.node!=null,"no distant survivors after jump")
  await process_frame
  check(not is_instance_valid(held) and not is_instance_valid(grass),"old batches freed")
  cam.position=Vector3.ZERO
  s.stream(cam)
  check(by_key.grass.node!=null and s.lab_queue.size()==2,"return reloads the same survey")
  cam.position.x=160.
  s.stream(cam)
  check(by_key.pole.node!=null and s.lab_queue.is_empty(),"jump drops stale queue")
  var rear=Camera3D.new()
  g.add_child(rear)
  rear.position=Vector3(580,0,0)
  rear.far=57.
  g.mirrors.cameras.append(rear)
  g.mirrors.enabled=true
  s.stream(cam)
  check(by_key.palm.node!=null,"rear view remains populated")
 else:check(g.lab_scenery==null and s.lab_rows.is_empty(),"baseline unchanged")
 g.free()
 if errors==0:print("PASS scenery batches ",on)
 quit(int(errors>0))
