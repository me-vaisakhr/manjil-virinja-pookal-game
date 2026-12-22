extends SceneTree
const Fleet=preload("res://fleet.gd")
const Mirror=preload("res://rear_mirror.gd")
class Host extends Node3D:
 var loan={"active":true,"art":null,"detail":0}
 var distance_lod={"average":.033,"phone":true,"safe":false,"tier":0}
 var mode="foot"
 var board={}
 var travel_view=false
 var cam=Camera3D.new()
 var jeep_art
 func message(_txt,_time):pass

func frame(m,g):
 # The headless renderer doesn't produce a new frame number. Emulate
 # its change once per rendered frame, including catch-up ticks.
 m.last_frame=-1
 if m.get("last_stage")!=null:m.last_stage=-1
 for v in m.views:v.render_target_update_mode=SubViewport.UPDATE_DISABLED
 m.tick(g,1./30.)
 m.tick(g,1./30.)
 var passes=0
 for v in m.views:
  if v.render_target_update_mode==SubViewport.UPDATE_ONCE:passes+=1
 assert(passes<=1)
 return [m.views.size(),m.lenses.size(),m.ready,passes]
func _init():run.call_deferred()
func run():
 var g=Host.new()
 root.add_child(g)
 g.add_child(g.cam)
 g.cam.current=true
 var m=Mirror.new()
 var mobile=m.get("last_stage")!=null
 g.jeep_art=Fleet.mount(g,"jeep")
 assert(frame(m,g)==[0,0,0,0])
 g.mode="jeep"
 g.travel_view=true
 var cold=[]
 for j in 8:cold.append(frame(m,g))
 print("Cold switch [targets,lenses,readyMask,passes] ",cold)
 if mobile:
  assert(cold[0]==[0,0,0,0])
  assert(cold[1]==[2,0,0,0])
  assert(cold[2]==[2,2,0,0])
  for view in m.views:assert(view.scaling_3d_scale<1. and view.scaling_3d_scale>.98)
 assert(m.ready==3 and m.enabled)
 var pair=m.views.duplicate()
 g.travel_view=false
 assert(frame(m,g)==[2,2,0,0])
 g.travel_view=true
 var warm=[]
 for j in 4:warm.append(frame(m,g))
 print("Warm switch ",warm)
 if mobile:assert(warm[0]==[2,2,0,0])
 assert(m.ready==3)
 if mobile:
  g.distance_lod.tier=2
  frame(m,g)
  assert(m.cameras[0].far==32 and m.cameras[1].far==32)
  g.distance_lod.tier=0
  frame(m,g)
  assert(m.cameras[0].far==57 and m.cameras[1].far==57)
 g.mode="foot"
 assert(frame(m,g)==[2,0,0,0])
 g.mode="drive"
 g.travel_view=false
 g.loan.art=Fleet.mount(g,"taxi")
 for j in 18:assert(frame(m,g)[3]==0)
 if mobile:assert(m.lenses.size()==1 and m.views==pair)
 m.toggle(g)
 for j in 4:frame(m,g)
 assert(m.enabled and m.ready==3 and m.views==pair)
 g.board={"out":true}
 assert(frame(m,g)==[2,0,0,0])
 assert(not m.enabled and m.requested==-1)
 print("PASS mobile switches, no duplicate catch-up pass, disabled hidden cameras, reuse across vehicles, manual override and boarding")
 g.free()
 quit()
