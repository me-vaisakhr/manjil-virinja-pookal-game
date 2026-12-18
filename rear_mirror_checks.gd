extends SceneTree

# Headless checks use real fleet pivots and an intentionally rotated body.
# The capture run exercises pixels. This checks the geometry and scheduling.
const Fleet=preload("res://fleet.gd")
const Mirror=preload("res://rear_mirror.gd")
class Host extends Node3D:
 var loan={"active":true,"art":null,"detail":0}
 var riding={"active":null}
 var distance_lod={"average":.016}
 var mode="foot"
 var board={}
 var travel_view=true
 var cam=Camera3D.new()
 var jeep_art
 var dialogue=""
 func message(_txt,_time):pass
var fails=0
var checks=0
func verify(ok,label):
 checks+=1
 if not ok:
  fails+=1
  push_error(label)

func _init():call_deferred("run")
func run():
 var g=Host.new()
 root.add_child(g)
 g.add_child(g.cam)
 g.cam.current=true
 var m=Mirror.new()
 m._outline(216.,124.)
 var flip_ok=m.rim.size()>=20
 for j in m.rim.size():
  var uv=m.rim[j]/m.last_size
  flip_ok=flip_ok and is_equal_approx(uv.x+m.reflected[j].x,1.) and is_equal_approx(uv.y,m.reflected[j].y)
 verify(flip_ok,"HUD reverses left and right without inverting the horizon")
 m.tick(g,.016)
 verify(m.views.is_empty() and not m.toggle(g),"No mirrors on foot")
 var frame=Transform3D(Basis(Vector3.UP,-1.13)*Basis(Vector3.RIGHT,.064),Vector3(128,2.3,-208))
 var lenses=0
 for key in Mirror.FIT:
  var art=Fleet.mount(g,key)
  art.transform=frame
  match key:
   "jeep":
    g.mode="jeep"
    g.jeep_art=art
   "scooter","bullet":
    g.mode="moto"
    g.riding.active={"art":art,"state":"ride"}
   _:
    g.mode="drive"
    g.loan.art=art
  g.travel_view=false
  m.tick(g,.016)
  verify(not m.enabled,key+" chase view does not render by default")
  g.travel_view=true
  for j in 2:
   m.last_frame=-1
   m.tick(g,1./60.)
  verify(m.views.size()==2 and m.ready==3 and m.enabled,key+" automatic cabin activation")
  verify(m.lenses.size()==(1 if key in Mirror.RIGHT_ONLY else 2),key+" physical glass count")
  lenses+=m.lenses.size()
  for lens in m.lenses:
   verify(lens.visible and lens.layers==Mirror.LENS_LAYER,key+" physical panel active")
   var parent=lens.get_parent()
   var mesh=parent.get_node("alloy")
   var target=lens.position
   var min_d=1000.
   for v in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:min_d=minf(min_d,v.distance_to(target))
   verify(min_d<.091,key+" mount within polished face, closest vertex "+str(min_d))
  for i in 2:
   var cam=m.cameras[i]
   var side=(1 if i==0 else -1)
   var p=art.to_local(cam.global_position)
   var back=frame.basis.inverse()*(-cam.global_basis.z)
   verify(cam.get_world_3d()==g.get_world_3d() and g.get_viewport().get_camera_3d()==g.cam,key+" world shared and main camera remains current")
   verify(cam.cull_mask&Mirror.LENS_LAYER==0 and not cam.is_position_behind(art.to_global(Vector3(side*2.,p.y,-10.))),key+" see behind and exclude lens feedback")
   verify(p.x*side>0. and back.z<-.85 and back.y<0. and back.x*side>.2,key+" camera side, yaw and road framing")
   var old=m.pose(i)
   art.rotate_y(.56)
   art.position.z-=3.
   var rel=frame.affine_inverse()*old
   var moved=art.global_transform.affine_inverse()*m.pose(i)
   verify(moved.origin.distance_to(rel.origin)<.0001 and moved.basis.is_equal_approx(rel.basis),key+" rigid mount follows vehicle")
   art.transform=frame
  if key in ["bullet","scooter"]:
   var front=art.get_node("Fork")
   var ref=m.pose(0)
   front.rotation.y=.27
   verify(ref.origin.distance_to(m.pose(0).origin)>.07,key+" mirror responds to handlebar rotation")
  verify(m.toggle(g),key+" 8 switches off")
  m.tick(g,.016)
  verify(not m.enabled and m.views.all(func(v):return v.render_target_update_mode==SubViewport.UPDATE_DISABLED),key+" disabled rendering")
  g.travel_view=false
  m.toggle(g)
  m.last_frame=-1
  m.tick(g,.016)
  verify(m.enabled and m.ready==1,key+" 8 enables chase view")
  m.tick(g,.2)
  verify(m.ready==1,key+" no double refresh on catch up")
  g.board={"out":true}
  m.tick(g,.016)
  verify(not m.enabled and m.requested<0 and m.lenses.is_empty(),key+" disable and release lenses on exit")
  g.board.clear()
  art.free()
 g.mode="foot"
 m.tick(g,.02)
 verify(m.views.size()==2,"One pair of render targets for the whole fleet")
 print("Mirrors ",Mirror.FIT.size()," vehicles, ",lenses," lenses, ",checks," checks, ",fails," failures")
 g.free()
 quit(int(fails>0))
