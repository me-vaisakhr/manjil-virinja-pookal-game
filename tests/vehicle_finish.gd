# Check both the KV loader and compact export with --main-pack.
extends SceneTree
const Fleet=preload("res://fleet.gd")
const Finish=preload("res://vehicle_finish.gd")
const Enamel=preload("res://enamel.gd")
const Crush=preload("res://crumple.gd")
var failures=0

func check(ok,info):
 if ok:print("PASS ",info)
 else:
  push_error(info)
  failures+=1

func surface(art,path):
 return art.get_node(path).mesh.surface_get_material(0)

func _initialize():run.call_deferred()

func run():
 for key in Fleet.MODELS:
  var model=Fleet.mount(root,key)
  var ok=true
  for path in model.get_meta("paint_parts"):
   var part=path.get_slice("/",0)
   var kind=path.get_slice("/",1)
   var m=surface(model,path)
   if key in ["canoe","paddle"] or part.ends_with("Chest") or part=="Steering":
    if not m is StandardMaterial3D:ok=false
   elif kind in ["paint","alloy"]:
    if not m is ShaderMaterial or m.shader!=Finish.Coat or not m.get_shader_parameter("grain_rough"):ok=false
   elif kind=="glass":
    if not m is ShaderMaterial or m.shader!=Finish.Glass:ok=false
  check(ok,key+" materials on the right parts")
  model.free()
 var car=Fleet.mount(root,"taxi")
 var twin=Fleet.mount(root,"taxi")
 var truck=Fleet.mount(root,"lorry")
 var paint=surface(car,"Body/paint")
 var chrome=surface(car,"Body/alloy")
 var enamel=surface(truck,"Body/paint")
 var steel=surface(truck,"Wheel0L/alloy")
 check(paint==surface(twin,"Body/paint") and chrome==surface(twin,"Body/alloy"),"Duplicate cars reuse finish resources")
 check(paint.get_shader_parameter("layers").x>enamel.get_shader_parameter("layers").x and paint.get_shader_parameter("rough")<enamel.get_shader_parameter("rough"),"Coach paint has a wider, weaker highlight")
 check(chrome.get_shader_parameter("metal")>.8 and chrome.get_shader_parameter("rough")<steel.get_shader_parameter("rough"),"Polished trim and pressed rims have distinct metal responses")
 var original=twin.get_node("Body/paint").mesh
 Enamel.apply(car,"taxi",{"body":Color("9b1919"),"wear":.2})
 var red=car.get_node("Body/paint").mesh
 check(red!=original and surface(car,"Body/paint")==paint and twin.get_node("Body/paint").mesh==original,"Repainting preserves the coating and isolates the livery")
 var state={"sites":[[.61,.24,2.12,0.,-1.,.82,.12,"bb8110",.6]],"parts":{"windscreen":true,"glass_left":true,"lamp_l":true}}
 var live=Finish.live.size()
 for i in 3:
  var item=Crush.bind(car,state,false)
  var body=car.get_node("Body/paint").material_override
  var pane=car.get_node("Body/glass").material_override
  var shared=surface(twin,"Body/glass")
  var metal=car.get_node("Body/alloy").material_override
  Finish.sync({"finish_wet":.75,"finish_detail":i,"finish_day":.4})
  var synced=true
  for m in [body,pane,metal,shared,paint,steel]:
   if not m or m.get_shader_parameter("finish_detail")!=i or m.get_shader_parameter("finish_wet")!=.75:synced=false
  check(synced,"Changing weather and tier reaches damaged and intact paint, metal and glass at tier "+str(i))
  check(body.get_shader_parameter("layers")==paint.get_shader_parameter("layers") and metal.get_shader_parameter("metal")==chrome.get_shader_parameter("metal") and pane.next_pass and not shared.next_pass,"Dents keep the original material and cracks remain local")
  Crush.release(item)
  check(live==Finish.live.size() and car.get_node("Body/paint").get_active_material(0)==paint and car.get_node("Body/paint").mesh==red,"Repair leaves the custom paint intact and releases temporary finishes")
  Finish.sync({"finish_wet":0.,"finish_day":1.})
 var water=ShaderMaterial.new()
 water.shader=preload("res://river_surface.gdshader")
 water.set_shader_parameter("water_detail",1)
 water.set_shader_parameter("sky_tint",Color("a4b2c0"))
 water.set_shader_parameter("zenith",Color("425368"))
 var g={"water_mat":water,"atmosphere":{"daylight":.25},"weather_amount":.75,"monsoon":{"film":.5}}
 Finish.update(g)
 check(paint.get_shader_parameter("finish_day")==.25 and chrome.get_shader_parameter("finish_wet")==.75 and steel.get_shader_parameter("finish_detail")==1,"Village lighting, rain and graphics tier reach all finishes")
 Finish.update(g,true)
 check(chrome.get_shader_parameter("showroom") and paint.get_shader_parameter("finish_wet")==0. and paint.get_shader_parameter("finish_day")==1.,"The garage keeps dry studio lighting during rain")
 g.weather_amount=0.
 Finish.update(g)
 var pane=surface(car,"Body/glass")
 check(not chrome.get_shader_parameter("showroom") and chrome.get_shader_parameter("finish_day")==.25 and pane.get_shader_parameter("finish_sky")==Color("a4b2c0") and is_equal_approx(paint.get_shader_parameter("finish_wet"),snappedf(.5*.67,1./64.)),"Leaving the studio restores the evening sky and residual wetness")
 car.free()
 twin.free()
 truck.free()
 quit(int(failures!=0))
