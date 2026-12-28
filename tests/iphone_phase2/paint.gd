# Run the packed lab both with and without --lab-paint. Drive the existing
# distance selector with a moving lorry and compare every painted surface
# against an identical lorry with its full livery applied in a single step.
extends SceneTree
const Fleet=preload("res://fleet.gd")
const Freight=preload("res://freight.gd")
const Paint=preload("res://enamel.gd")
const Finish=Paint.Finish
const RED={"body":Color("b84325"),"roof":Color("eeddbb"),"trim":Color("241201"),"wear":.31}
const GREEN={"body":Color("316f52"),"roof":Color("3c553e"),"rims":Color("352f27")}

class Road extends Node3D:
 var cam=Camera3D.new()
 var sun=DirectionalLight3D.new()
 var traffic=[]
 var ride=null
 var hailed=null
 var board={}
 var ready_to_play=true

var failures=0
var checks=0
func check(value,label):
 checks+=1
 if not value:
  failures+=1
  push_error(label)

func lorry(g):
 var body=Node3D.new()
 g.add_child(body)
 var art=Fleet.mount(body,"lorry")
 Freight.bed(art,"lorry",true)
 Freight.show_load(art,"timber",3)
 art.set_meta(&"paint_tier",Finish.FACTORY)
 g.traffic.append({"model":"lorry","art":art,"body":body})
 return art

func tier(art):
 return art.get_meta(&"paint_tier")

func same_mesh(a,b):
 if a==b:return true
 return a.surface_get_arrays(0)==b.surface_get_arrays(0) and a.surface_get_material(0)==b.surface_get_material(0)

func matches(art,reference):
 var parts=art.get_meta(&"paint_parts")
 var other=reference.get_meta(&"paint_parts")
 for key in parts:
  if not same_mesh(parts[key].mesh,other[key].mesh):
   printerr("Mismatch on ",key)
   return false
 return same_mesh(art.get_node("DistanceShell").mesh,reference.get_node("DistanceShell").mesh)

func original_parts(entry,original):
 for i in entry.parts.size():
  var p=entry.parts[i]
  if p.mesh!=original[i] or p.has_meta(&"factory_mesh") or p.has_meta(&"enamel_delta"):return false
 return not entry.car.art.has_meta(&"lab_partial")

func covered(entry):
 return entry.shell.visible and not entry.near and entry.parts.all(func(p):return p.layers==0)

func _initialize():run.call_deferred()
func run():
 var active=OS.get_cmdline_user_args().has("--lab-paint")
 var g=Road.new()
 root.add_child(g)
 g.add_child(g.cam)
 g.add_child(g.sun)
 g.cam.far=24.
 var l=load("res://distance_lod.gd").new()
 var art=lorry(g)
 var second=lorry(g)
 var reference=lorry(g)
 # Build actual fleet shells with the native setup. Skip the browser UI
 # and manually apply the same compatibility flags and 24 m camera.
 l.web=false
 l.setup(g)
 l.web=true
 l.safe=true
 l.phone=false
 l.tier=2
 l.outdoor_far=24.
 check(l.iphone_start and l.lab_paint==active and l.entries.size()==3,"iPhone selector and real lorry shells")
 l.entries.pop_back()
 var entry=l.entries[0]
 var original=entry.parts.map(func(part):return part.mesh)
 var cargo=art.get_node("Body/Freight")
 var timber=cargo.mesh
 var factory_shell=entry.shell.mesh
 var body=entry.car.body
 var other=second.get_parent()
 other.position.z=-80.
 body.position.z=-21.
 for vehicle in [art,second,reference]:Paint.apply(vehicle,"lorry",RED)
 Paint.set_tier(reference,"lorry",Finish.FULL)
 var panel_count=Paint.lab_repaints
 check(panel_count>2,"Multiple lorry panels require paint")
 l.select_meshes(g)
 check(covered(entry) and tier(art)==Finish.SHELL and original_parts(entry,original),"Shell painted independently")
 body.position.z=-13.91
 l.select_meshes(g)
 check(covered(entry) and tier(art)==(Finish.SHELL if active else Finish.FULL),"D preheats at 13.91 m, staged mode waits")
 var start=Paint.lab_repaints
 check(start==(panel_count if active else panel_count*2),"No premature full-body allocation in staged mode")
 body.position.z=-10.8
 other.position.z=-10.7
 # Wait through the initial frame that built the independent reference.
 await process_frame
 var frames=0
 var worst=0
 while tier(art)!=Finish.FULL and frames<64:
  await process_frame
  var before=Paint.lab_repaints
  l.select_meshes(g)
  l.select_meshes(g)
  var cost=Paint.lab_repaints-before
  worst=maxi(worst,cost)
  check(cost>0 and cost<=2 and Paint.lab_panels<=2,"Optional work bounded across repeated ticks")
  check(covered(entry) and covered(l.entries[1]),"No partly painted panels visible")
  check(cargo.visible and cargo.mesh==timber and art.get_node("Body/paint").mesh.has_meta(&"bare"),"Timber and deck persist during staging")
  frames+=1
 check(tier(art)==Finish.FULL and not art.has_meta(&"lab_partial"),"Preparation completes")
 check(Paint.lab_repaints-start==(panel_count if active else 0),"Each required panel built once")
 check(Paint.lab_staged==(panel_count if active else 0),"Staged count matches actual work")
 other.position.z=-80.
 body.position.z=-8.
 l.select_meshes(g)
 check(entry.near and not entry.shell.visible and matches(art,reference),"Complete close-up matches direct paint")
 for i in entry.parts.size():check(entry.parts[i].layers==entry.layers[i],"Original mesh layers restored")
 body.position.z=-20.
 l.select_meshes(g)
 check(covered(entry) and original_parts(entry,original),"Release restores shared body with empty deck")
 if active:
  await process_frame
  body.position.z=-10.
  l.select_meshes(g)
  check(art.has_meta(&"lab_partial") and covered(entry),"Partial work while approaching")
  body.position.z=-16.1
  l.select_meshes(g)
  check(original_parts(entry,original) and covered(entry),"Retreat releases unfinished paint")
  await process_frame
  body.position.z=-10.
  l.select_meshes(g)
  check(art.has_meta(&"lab_partial"),"Approach starts fresh work")
 Paint.apply(art,"lorry",GREEN)
 Paint.apply(reference,"lorry",GREEN)
 check(original_parts(entry,original) and covered(entry),"A livery change cancels any partial paint")
 await process_frame
 body.position.z=-10.
 l.select_meshes(g)
 check(covered(entry) and art.has_meta(&"lab_partial")==active,"New palette prepares behind shell")
 g.board={"art":art}
 l.select_meshes(g)
 check(entry.near and tier(art)==Finish.FULL and matches(art,reference),"Boarding completes the new paint immediately")
 check(cargo.visible and cargo.mesh==timber and entry.shell.mesh.has_meta(&"bare"),"No original freight appears through replacement cargo")
 g.board={}
 body.position.z=-50.
 l.select_meshes(g)
 check(tier(art)==Finish.FACTORY and original_parts(entry,original) and entry.shell.mesh==factory_shell,"Factory body and shell restored on departure")
 check(art.get_meta(&"stream_paint")==GREEN,"Palette remembered on departure")
 g.free()
 if failures==0:print("PASS paint ",active," · ",checks," assertions · ",panel_count," lorry panels · ",frames," preparation frames · max ",worst," optional panels/frame")
 quit(int(failures>0))
