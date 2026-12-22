extends SceneTree
var errors=[]
func _initialize():run.call_deferred()
func check(ok,why):
 if not ok:
  errors.append(why)
  printerr("FAIL ",why)

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var houses=g.households
 var home=houses.houses[0]
 var k=houses.kitchen
 g.day=1
 g.mins=540.
 g.leave_vehicle(g.new_markers.Kitchen)
 houses._scan(g.pos)
 g.fish=0
 g.flags.clear()
 g.update_prompt()
 check(g.active=="Kitchen","Home kitchen prompt")
 g.interact()
 check(g.dialogue.contains("Aduppu"),"Open utensils without food")
 g.choose(0)
 check(k.level(g,home)==0,"Boil requires water")
 g.flags.water=true
 g.interact()
 g.choose(0)
 k.tick(g,.1,null)
 check(not g.flags.water and k.level(g,home)==1,"Consume water once")
 check(g.stove_flame.visible and g.hearth.visible,"Boiling water lights the home stove")
 check(k.plume and k.plume.visible and k.plume.position.y>3.5,"Smoke leaves through the stack")
 check(k.draught and k.draught.visible and k.draught.position.is_equal_approx(home.frame.origin),"Indoor smoke reaches the hood")
 check(k.stain and k.stain.visible,"First use deposits soot")
 g.stamina=30.
 k.use(g,home)
 g.choose(0)
 check(g.stamina==30.,"Water still hot")
 var data=JSON.parse_string(JSON.stringify(k.snapshot()))
 k.restore(g,data)
 g.mins+=3.
 k.use(g,home)
 g.choose(0)
 check(g.stamina==46. and k.level(g,home)==1,"Cup survives reload")
 k.use(g,home)
 g.choose(0)
 check(g.stamina==46.,"Cup cannot be poured twice")
 g.fish=1
 g.update_prompt()
 var key=InputEventKey.new()
 key.keycode=KEY_X
 key.pressed=true
 g._unhandled_input(key)
 check(g.dialogue.contains("Aduppu") and g.fish==1,"Utensils shortcut keeps ingredients")
 g.choose(3)
 g.leave_vehicle(g.new_markers.Kitchen+Vector3(.78,-.63,.75))
 g.update_prompt()
 g.interact()
 check(g.dialogue.contains("Aduppu") and g.fish==1,"Kettle end supports touch access with food")
 g.choose(3)
 g.leave_vehicle(g.new_markers.Kitchen)
 g.update_prompt()
 g.interact()
 check(g.fish==0 and k.level(g,home)==2,"Fish shortcut retained and darkens hood")
 g.mins+=4.
 k.tick(g,.1,null)
 check(not g.hearth.visible and not g.stove_flame.visible,"Fire and light die down together")
 check(not k.plume.visible and not k.draught.visible and k.stain.visible,"Smoke stops and soot remains")
 k.use(g,home)
 g.choose(2)
 check(k.level(g,home)==0,"Player scrubs cooled stove")
 for h in [houses.houses[1],houses.houses[2],houses.district.values()[0]]:
  g.leave_vehicle(h.frame*Vector3(2.49*h.k,.38,-1.76))
  houses._scan(g.pos)
  g.update_prompt()
  check(g.active=="Household" and g.prompt.contains("utensils"),"Use utensils in mirrored kitchens")
  var count=k.level(g,h)
  g.flags.rice=true
  g.interact()
  g.choose(1)
  k.tick(g,.1,null)
  check(not g.flags.rice and k.level(g,h)==count+1 and k.lit==h,"Kanji lights local hearth")
  k.use(g,h)
  g.choose(2)
  check(k.level(g,h)==count+1,"Wait for a cold stove")
  g.mins+=3.
  k.tick(g,.1,null)
  k.use(g,h)
  g.choose(2)
  check(k.level(g,h)==0,"Cleaning specific kitchen")
 g.day=2
 k.restore(g,JSON.parse_string(JSON.stringify(k.snapshot())))
 check(k.level(g,houses.houses[1])==3 and k.level(g,home)==0,"Scheduled meals deposit soot only in occupied houses")
 k.restore(g,{"1":{"uses":-8},"nonsense":[]})
 check(k.records.is_empty(),"Ignore malformed state")
 print("Domestic kitchen failures ",errors.size())
 quit(errors.size())
