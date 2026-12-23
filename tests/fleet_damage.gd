extends SceneTree
# Exercise the same compressed vehicle assets and materials used by the web game.
const Damage=preload("res://damage.gd")
const Fleet=preload("res://fleet.gd")
const Crush=preload("res://crumple.gd")
class Scene extends Node3D:
 var jeep=VehicleBody3D.new()
 var weather_amount=0.
 var note=""
 var motor={"antifreeze":1.,"temp":88.,"running":true}
 var atmosphere={"lamps":{"jeep_front":Node3D.new()}}
 var car_steer=0.
 var car_velocity=7.
 var mode="jeep"
 var beams=[]
 func message(s,_duration):note=s
 func surface_height(_x,_z):return 0.
var failures=0
var checks=0

func check(ok,why):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",why)

func _initialize():run.call_deferred()
func run():
 var g=Scene.new()
 root.add_child(g)
 g.add_child(g.jeep)
 var pair=g.atmosphere.lamps.jeep_front
 g.add_child(pair)
 for x in [1.,-1.]:
  var lens=MeshInstance3D.new()
  pair.add_child(lens)
  lens.position.x=x*.45
  var lamp=SpotLight3D.new()
  g.add_child(lamp)
  lamp.position.x=x*.45
  g.beams.append(lamp)
 var damage=Damage.new()
 damage.setup(g)
 for shader in [Crush.SKIN,Crush.SCUFF]:
  check(shader.get_shader_uniform_list().size()>=6,"compiled shader uniforms")
 for key in Damage.Ends:
  var art=Fleet.mount(g,key)
  var copy=Fleet.mount(g,key)
  var body=art.get_node("Body/paint")
  var spare=copy.get_node("Body/paint")
  var lim=Damage.Ends[key]
  var point=Vector3(Crush.WIDTH[key]*.62,lim.z+.09,-lim.y if key=="bike" else lim.x)
  var event={"point":point,"normal":Vector3.FORWARD,"speed":14.,"slide":5.,"paint":Color("e58c0d")}
  check(damage.hit(g,key,key,art,14.,-.1,"Tree or post",event),key+" impact")
  var s=damage.records[key].sites[0]
  check(Crush.location(s).is_equal_approx(point) and s[6]>.08 and s[8]>.9,key+" dent & paint")
  var c=damage.components(key)
  check(c.has("wheel") and c.has("lamp_l")== (key!="bike"),key+" damage flags")
  if key not in Crush.SINGLE:
   check(not c.has("lamp_r") and c.has("radiator"),key+" opposite lamp intact")
  var binding=damage.panels[key]
  check(spare.mesh==body.mesh and spare.material_override==null and body.material_override!=null,key+" independent cage")
  var old=body.mesh
  body.mesh=old.duplicate()
  Crush.animate(binding,.18)
  check(body.material_override.get_shader_parameter("onset")==1.,key+" deformation survives streaming")
  if c.has("door_l"):
   check(art.get_node("FrontL/paint").rotation.y<-.1 and art.get_node("FrontL").rotation.y==0.,key+" hinge yields, driver controls remain available")
  if key=="jeep":
   damage._mechanics(g,key,key,damage.records[key],.25)
   check(not pair.get_child(0).visible and not g.beams[0].visible and pair.get_child(1).visible and g.beams[1].visible,"one lamp and beam go dark")
   check(g.motor.antifreeze<1. and g.jeep.steering>0.,"coolant leak and steering pull")
   check(art.get_node("Bonnet/paint").rotation.x<-.1,"bonnet lift")
  var snapshot=JSON.parse_string(JSON.stringify(damage.snapshot()))
  damage.restore(snapshot)
  check(body.material_override==null and body.material_overlay==null,key+" clean release")
  damage._mark(key,key,art)
  check(damage.components(key)==c and damage.records[key].sites.size()==1 and body.material_override!=null,key+" restored")
  damage.repair(g,key)
  check(body.material_override==null and damage.components(key).is_empty() and damage.loss(key)==0.,key+" restored finish")
  if key=="jeep":
   check(pair.get_child(0).visible and g.motor.antifreeze==1.,"lens and coolant restored")
   check(art.get_node("Bonnet/paint").transform==Transform3D.IDENTITY,"hinge restored")
  art.free()
  copy.free()
 var a=Fleet.mount(g,"taxi")
 var b=Fleet.mount(g,"taxi")
 var post={"point":Vector3(.57,.16,2.17),"normal":Vector3.FORWARD,"post":.14}
 check(damage.hit(g,"taxi","taxi",b,13.89,0.,"Tree or post",post),"taxi into narrow post")
 var frame=damage.panels.taxi
 Crush.animate(frame,.08)
 check(b.position.z>.25 and b.position.z<.34 and not damage.components("taxi").has("door_l"),"taxi compresses with door latched")
 var saved=JSON.parse_string(JSON.stringify(damage.snapshot()))
 damage.restore(saved)
 damage._mark("taxi","taxi",b)
 check(b.position==Vector3.ZERO and damage.records.taxi.sites[0][9]==.14,"restore keeps post dent without replaying lunge")
 var invalid=damage.records.taxi.sites[0].duplicate()
 invalid[9]=-1.
 check(Crush.load_sites([invalid]).is_empty(),"reject malformed width")
 damage.repair(g,"taxi")
 check(damage.hit(g,"taxi","taxi",b,13.,0.,"Wall",{"normal":Vector3.LEFT,"point":Vector3(.84,.21,.35)}),"door impact")
 Crush.animate(damage.panels.taxi,.18)
 check(b.position==Vector3.ZERO and b.get_node("FrontL/paint").rotation.y<-.1,"door yields on side impact without post travel")
 damage.repair(g,"taxi")
 var e={"point":Vector3(-.68,.2,2.16),"normal":Vector3.FORWARD,"transient":true}
 g.note="Keep"
 check(damage.hit(g,"npc_9","taxi",a,12.,0.,"Car",e),"second driver")
 check(g.note=="Keep" and damage.snapshot().is_empty(),"second driver silent and temporary")
 check(damage.hit(g,"taxi","taxi",b,12.,0.,"Car",{"point":Vector3(.61,.1,2.17)}),"independent cooldown")
 check(damage.components("taxi").has("lamp_l") and damage.components("npc_9").has("lamp_r"),"independent hit sides")
 damage.clear_transient("npc_9")
 check(a.get_node("Body/paint").material_override==null and damage.panels.has("taxi"),"transient cleanup")
 damage.repair(g,"taxi")
 for i in 6:
  damage.locks.clear()
  damage.hit(g,"taxi","taxi",b,6.,0.,"Wall",{"point":Vector3(.8,.2,-2.+.78*i),"speed":.7,"slide":6.,"normal":Vector3.LEFT,"paint":Color.RED})
 check(damage.records.taxi.sites.size()==3 and damage.components("taxi").is_empty(),"bounded scrapes without mechanical damage")
 for i in 300:damage._scatter(g,1./60.)
 check(damage.debris.is_empty(),"debris has limited lifetime")
 damage.records.taxi={"wear":.6,"side":1.,"rear":false,"fire":0.}
 damage.restore(damage.snapshot())
 damage._mark("taxi","taxi",b)
 check(damage.panels.has("taxi"),"legacy damage")
 damage.restore({})
 g.free()
 print("Fleet damage ",checks,", failures ",failures)
 quit(int(failures>0))
