extends SceneTree
# Pass the matching web chunk directory after -- to exercise live mesh swaps.
const Fleet=preload("res://fleet.gd")
const Damage=preload("res://damage.gd")
const Crush=preload("res://crumple.gd")
const Garage=preload("res://garage_service.gd")
const Rain=preload("res://glass_rain.gd")
const Stream=preload("res://vehicle_stream.gd")
class Host extends Node3D:
 var damage=Damage.new()
 var jeep=VehicleBody3D.new()
 var weather_amount=.5
 func message(_s,_duration):pass
 func surface_height(_x,_z):return 0.

var checks=0
var failures=0
var swaps=0
func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)

func _initialize():run.call_deferred()

func sample(pane,cracks):
 var area=cracks.get_shader_parameter("pane")
 var count=0
 for p in pane.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
  p+=cracks.get_shader_parameter("pivot")
  if absf(p.x)<area.x+.008 and p.z>area.w and p.y>area.y and p.y<area.z:count+=1
 return count

func swap(g,art,key,folder,cracks):
 var spec=JSON.parse_string(FileAccess.get_file_as_string("res://vehicle_stream.json"))[key]
 var data=FileAccess.get_file_as_bytes(folder.path_join(spec[0])).decompress(int(spec[1]),FileAccess.COMPRESSION_GZIP)
 var path=OS.get_user_data_dir().path_join("glass-%d.res"%OS.get_process_id())
 var out=FileAccess.open(path,FileAccess.WRITE)
 out.store_buffer(data)
 out.close()
 var stream=Stream.new()
 if not stream.install(key,path):
  check(false,key+" detail install")
  return
 var pane=art.get_node("Body/glass")
 var compact=pane.mesh
 stream.switch_mesh(g,art,key,true)
 check(pane.mesh!=compact and sample(pane,cracks)>4 and pane.material_override.next_pass==cracks,key+" detailed glass")
 stream.switch_mesh(g,art,key,false)
 check(pane.mesh==compact and pane.material_override.next_pass==cracks,key+" compact again")
 swaps+=1

func run():
 var g=Host.new()
 root.add_child(g)
 g.add_child(g.jeep)
 var damage=g.damage
 damage.setup(g)
 var rain=Rain.new()
 var args=OS.get_cmdline_user_args()
 for key in Damage.Ends:
  var art=Fleet.mount(g,key)
  var end=Damage.Ends[key]
  var hit={"point":Vector3(.23,end.z,end.x),"normal":Vector3.FORWARD}
  damage.hit(g,key,key,art,6.,0.,"Wall",hit)
  check(not damage.components(key).has("windscreen"),key+" slow bump")
  damage.repair(g,key)
  damage.hit(g,key,key,art,-14.,0.,"Wall",{"point":Vector3(.23,end.z,-end.y),"normal":Vector3.BACK})
  check(not damage.components(key).has("windscreen"),key+" rear")
  damage.repair(g,key)
  if key in Crush.TWO:
   damage.hit(g,key,key,art,14.,0.,"Wall",hit)
   check(not damage.components(key).has("windscreen"),key+" no pane")
   damage.repair(g,key)
   art.free()
   continue
  var pane=art.get_node("Body/glass")
  var shared=pane.mesh.surface_get_material(0)
  damage.hit(g,key,key,art,9.,0.,"Wall",hit)
  check(damage.components(key).has("windscreen") and not damage.components(key).has("glass_shattered"),key+" moderate crack")
  damage.repair(g,key)
  rain.mount(art)
  damage.hit(g,key,key,art,14.,0.,"Wall",hit)
  var c=damage.components(key)
  check(c.has("glass_left") and not c.has("glass_right") and c.has("glass_shattered"),key+" severe and local")
  var cracks=pane.material_override.next_pass
  check(cracks.shader.get_shader_uniform_list().size()>=7 and sample(pane,cracks)>4,key+" shader matches compact pane")
  check(cracks.get_shader_parameter("onset")<.1 and shared.next_pass==null,key+" growing and private")
  Crush.animate(damage.panels[key],.11)
  check(cracks.get_shader_parameter("onset")==1. and pane.material_overlay==rain.material,key+" rain remains")
  if args and DirAccess.dir_exists_absolute(args[0]):swap(g,art,key,args[0],cracks)
  check(Garage.quote(g,key,true).text.count("Windscreen")==1,key+" repair quoted once")
  damage.restore(JSON.parse_string(JSON.stringify(damage.snapshot())))
  check(pane.material_override==null and pane.material_overlay==rain.material,key+" clean release")
  damage._mark(key,key,art)
  check(damage.components(key)==c and pane.material_override.next_pass.get_shader_parameter("onset")==1.,key+" restored")
  rain.release()
  check(pane.material_overlay==null and pane.material_override!=null,key+" dry damage")
  damage.repair(g,key)
  check(pane.material_override==null and pane.mesh.surface_get_material(0)==shared,key+" repaired")
  art.free()
 damage.restore({})
 g.free()
 print("Windscreens ",checks," checks, ",swaps," streaming round trips, failures ",failures)
 quit(int(failures>0))
