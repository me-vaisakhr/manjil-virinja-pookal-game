extends SceneTree
const Glass=preload("res://glass_rain.gd")
const Fleet=preload("res://fleet.gd")
var failures=0
func check(ok,caption):
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",caption)

func _initialize():
 call_deferred("run")

func run():
 var water=Glass.new()
 var g={"weather_amount":0.,"mode":"foot","atmosphere":{"daylight":.9},"speed":11.,"loan":{}}
 var list=water.material.shader.get_shader_uniform_list()
 print("Uniforms ",list.size())
 var cab
 for model in Glass.SCREENS:
  cab=Fleet.mount(root,model)
  var part=cab.get_node("Body/glass")
  var blade=cab.get_node("Wipers")
  var mat=blade.mesh.surface_get_material(0)
  check(mat.shader.get_shader_uniform_list().size()>=4 and blade.visibility_range_end>35.,model+" 3D wiper geometry")
  var preserved=true
  for kind in Glass.Wipers.BAKED[model]:
   var spec=Glass.Wipers.BAKED[model][kind]
   var pts=cab.get_node("Body/"+kind).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
   for row in range(1,spec.size(),2):
    for j in range(spec[row],spec[row+1]):
     if pts[j]!=pts[spec[row]]:preserved=false
  check(preserved,model+" no duplicate old static blades")
  var dry=part.mesh.surface_get_material(0)
  g.loan.art=cab
  g.mode="drive"
  g.weather_amount=0.
  water.tick(g,6.)
  var clean=water.water==0. and (not part.material_overlay or water.material.get_shader_parameter("saturation")==0.)
  g.weather_amount=.98
  water.tick(g,.73)
  var first=water.travel
  var phase0=mat.get_shader_parameter("angle")
  water.tick(g,.25)
  var pane=water.material.get_shader_parameter("pane")
  var mount=mat.get_shader_parameter("mount")
  var pivot=water.material.get_shader_parameter("mount")
  var angle=mat.get_shader_parameter("angle")
  check(absf(phase0-angle)>.17 and absf(angle+.075+1.34*cos(TAU*minf(1.,water.travel/.85)))<.00001 and absf(pivot.y+cab.get_node("Body").position.y-mount.y)<.00001,model+" sweep matches wiped sector and glass pivot")
  var hits=0
  for p in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
   if absf(p.x)<pane.x+.008 and p.z>pane.w and p.y>pane.y and p.y<pane.z:hits+=1
  var glasses=0
  for key in cab.get_meta("paint_parts"):
   var node=cab.get_meta("paint_parts")[key]
   if key.ends_with("/glass"):
    glasses+=1
    if node.material_overlay==null:clean=false
   elif node.material_overlay==water.material or node.material_overlay==water.side:clean=false
  check(clean and hits>140 and water.attached.size()==glasses and part.material_overlay==water.material and part.mesh.surface_get_material(0)==dry and first!=water.travel and water.water>.95,model+" screen, wiper and no paint spill. Front vertices "+str(hits))
  g.weather_amount=0.
  water.tick(g,.25)
  var moist=water.water>.72
  water.tick(g,6.)
  check(moist and water.water==0. and water.travel==0. and absf(mat.get_shader_parameter("angle")+1.415)<.0001,model+" dries gradually and wiper returns to park")
  g.mode="ride"
  g.ride={"art":cab}
  g.weather_amount=.83
  water.tick(g,1.)
  check(water.current==cab and water.water>.8,model+" passenger view")
  g.mode="moto"
  water.tick(g,.016)
  check(water.attached.is_empty() and part.material_overlay==null,model+" exits to motorcycle without leaks")
  cab.free()
 g.bus_art=Fleet.mount(root,"bus")
 g.jeep_art=Fleet.mount(root,"jeep")
 g.mode="jeep"
 water.tick(g,.03)
 var p=g.jeep_art.get_node("Body/glass")
 var ok=p.material_overlay==water.material
 g.mode="bus"
 water.tick(g,.03)
 check(ok and p.material_overlay==null and g.bus_art.get_node("Body/glass").material_overlay==water.material,"switch driver to coach passenger")
 g.mode="foot"
 water.tick(g,.03)
 check(water.attached.is_empty() and g.bus_art.get_node("Body/glass").material_overlay==null,"on foot leaves both vehicles untouched")
 g.weather_amount=1.
 water.tick(g,.2)
 check(g.bus_art.get_node("Wipers").mesh.surface_get_material(0).get_shader_parameter("angle")>-.4 and water.attached.is_empty(),"nearby bus wipers sweep when observer is on foot")
 g.bus_art.free()
 g.jeep_art.free()
 print("GLASS failures = ",failures)
 quit(1 if failures else 0)
