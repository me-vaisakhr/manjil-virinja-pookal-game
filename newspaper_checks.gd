extends SceneTree
# godot --headless --path . --script newspaper_checks.gd
const Daily=preload("res://newspaper.gd")
var failures=0

class Village:
 extends Node3D
 var day=1
 var stock={}
 var flags={}
 var dialogue=""
 var actions=[]
 var speak_time=0.
 var left=0.
 var board={}
 var mode="foot"
 var swimming={"wet":false}
 var groves={"holding":false}
 var chaya={"active":false}
 var cafe=self
 var well={"busy":false}
 var village_dog={"petting":false}
 var fauna={"handling":{}}
 var paddy={"action":{}}
 var actor=Node3D.new()
 var stove_flame=Node3D.new()
 var lamp_flame=Node3D.new()
 var cam=Camera3D.new()
 var hero={"profile":{"skin":Color("a27048")},"root":Node3D.new(),"hands":[Node3D.new()]}
 var saves=0
 var muted=false

 func _ready():
  for obj in [actor,stove_flame,lamp_flame,cam,hero.root]:add_child(obj)
  hero.root.add_child(hero.hands[0])
  stove_flame.position=Vector3(-12.55,1.078,20.038)
  lamp_flame.position=Vector3(-8.28,1.47,25.49)

 func inside(p):return p.x< -9.49 and p.x> -14.14 and absf(p.z-23.)<4.1
 func menu(title,buttons):
  dialogue=title
  actions=buttons
 func choose(i):
  var callback=actions[i][1]
  dialogue=""
  actions=[]
  callback.call()
 func locked():return false
 func sit_tea():mode="sit"
 func save_game():saves+=1
 func stay():pass
 func finished(_t):pass
 func message(_t):pass

func _initialize():call_deferred("_run")

func check(ok,what):
 if not ok:
  failures+=1
  printerr("FAIL ",what)
 else:print("PASS ",what)

func _run():
 var g=Village.new()
 root.add_child(g)
 var daily=Daily.new()
 daily.setup(g)
 var tex=Daily.texture()
 check(tex!=null and tex.get_size()==Vector2(1200,840),"printed sheet loads at full reading size")
 check(daily.bench_copy.mesh==daily.carried.mesh and daily.bench_copy.mesh.get_aabb().size.z>.02,"copies share creased, layered geometry")
 daily.bench(g)
 check(daily.reading(g) and g.actions.size()==3,"bench has sit, take and fold choices")
 g.choose(0)
 check(g.mode=="sit" and daily.available(g),"sitting leaves the bench copy")
 g.mode="foot"
 daily.bench(g)
 g.choose(1)
 daily.tick(g,.016)
 daily._take(g)
 check(not daily.bench_copy.visible and daily.carried.visible and daily.count(g)==1,"one free copy per day moves from bench to hand")
 g.well.busy=true
 daily.tick(g,.05)
 check(not daily.carried.visible and daily.count(g)==1,"paper is put away for two-handed activities")
 g.well.busy=false
 daily.read(g)
 check(g.actions.size()==1,"no fire available away from home")
 g.choose(0)
 check(daily.count(g)==1,"folding consumes nothing")
 g.actor.position=Vector3(-8.3,.35,25.08)
 daily.read(g)
 check(g.actions.size()==1,"unlit lamp cannot ignite the newspaper")
 g.choose(0)
 g.flags.lamp=true
 daily.read(g)
 check(g.actions.size()==2,"lit lamp enables ignition")
 g.flags.lamp=false
 g.choose(1)
 check(daily.count(g)==1 and daily.source=="","extinguished lamp cancels stale ignition choice")
 g.flags.lamp=true
 g.day=2
 daily.tick(g,.016)
 check(daily.bench_copy.visible,"next day's issue appears")
 daily.bench(g)
 g.choose(1)
 for kind in ["lamp","stove"]:
  if kind=="stove":g.actor.position=Vector3(-12.53,.34,21.03)
  daily.read(g)
  check(g.actions.size()==2 and g.actions[1][0].contains(kind),"correct flame offered at "+kind)
  var before=daily.count(g)
  g.choose(1)
  daily._ignite(g,kind)
  check(daily.source==kind and daily.count(g)==before-1,"one copy consumed by "+kind)
  for i in 45:daily.tick(g,.05)
  check(daily.grip.visible and not g.hero.root.visible and daily.crackle.data.size()>100000,"hand holds the dry corner during close-up with generated crackle")
  var material=daily.burning.material_override
  check(daily.tongues.any(func(t):return t.visible) and daily.light.light_energy>0. and material.get_shader_parameter("spread")>.4,"fire advances across the sheet")
  g.actor.position.x+=.5
  g.cam.position=Vector3(3,0,4)
  for i in 55:daily.tick(g,.05)
  check(g.cam.position==Vector3(3,0,4) and daily.source=="" and daily.burning==null and daily.tongues.is_empty(),"walking releases camera and spent copy disappears")
  g.hero.root.show()
 daily.read(g)
 check(g.dialogue=="" and daily.count(g)==0 and g.saves==2,"empty inventory cannot be burned")
 g.queue_free()
 await process_frame
 quit(1 if failures else 0)
