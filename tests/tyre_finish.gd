extends SceneTree
# Run both against the project and with --main-pack /tmp/mobile.pck.
const Fleet=preload("res://fleet.gd")
const Tyres=preload("res://wheel_damage.gd")
const Finish=preload("res://vehicle_finish.gd")
const Tread=preload("res://tyre_finish.gdshader")
var failures=0

func check(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  printerr("FAIL ",label)

func _initialize():run.call_deferred()

func run():
 var use={}
 for key in Fleet.MODELS:
  if key in ["canoe","paddle"]:continue
  var art=Fleet.mount(root,key)
  var parts=art.get_meta("paint_parts")
  var labels=[]
  var fitted=true
  var isolated=true
  for path in parts:
   var node=parts[path]
   var skin=node.mesh.surface_get_material(0)
   var tread=skin is ShaderMaterial and skin.shader==Tread
   var label=path.get_slice("/",0)
   if not path.ends_with("/tyre") or "Wheel" not in label:
    if tread and skin.get_shader_parameter("axle"):isolated=false
    continue
   if not tread or not skin.get_shader_parameter("axle"):
    fitted=false
    continue
   var radius=node.mesh.get_aabb().size.y*.5
   if absf(radius-skin.get_shader_parameter("radius"))>.016:fitted=false
   if not skin.get_shader_parameter("grain") or not skin.get_shader_parameter("grain_rough"):fitted=false
   use[key]=skin.get_shader_parameter("rubber_wear")
   if Tyres.valid_name(label,key):labels.append(label)
  check(fitted and isolated and labels.size()>=2,key+" tyre masks fit axles and exclude trim")
  var item={"art":art}
  var before=Finish.live.size()
  Tyres.bind(item,labels,false)
  Finish.sync({"finish_wet":.8,"finish_detail":0})
  var kept=not labels.is_empty() and item.get("tyres",[]).size()==labels.size()
  for t in item.get("tyres",[]):
   var src=t.tyre.mesh.surface_get_material(0)
   if not is_equal_approx(t.skin.get_shader_parameter("finish_wet"),.8):kept=false
   if t.skin.get_shader_parameter("finish_detail")!=0:kept=false
   for field in ["grain","grain_rough","rubber_wear","axle"]:
    if src.get_shader_parameter(field)!=t.skin.get_shader_parameter(field):kept=false
  Tyres.release(item)
  if Finish.live.size()!=before:kept=false
  Finish.sync({"finish_wet":0.,"finish_detail":2})
  for label in labels:
   if parts[label+"/tyre"].material_override:kept=false
  check(kept,key+" punctures preserve the casing finish and release on repair")
  art.free()
 check(use.get("lorry",0.)>use.get("taxi",1.),"A goods lorry carries more mud than the Ambassador")
 quit(int(failures>0))
