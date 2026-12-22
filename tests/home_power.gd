extends SceneTree
const Layout=preload("res://shop_layout_checks.gd")
var g
var power
var failures=[]
func _initialize():run.call_deferred()

func check(ok,reason):
 if ok or reason in failures:return
 printerr("FAIL ",reason)
 failures.append(reason)

func visit(p):
 g.pos=p
 g.actor.position=p
 g.households.tick(g,.05)
 g.update_prompt()

func press(key=KEY_E):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=key
 g._unhandled_input(e)

func wait_for_rotor():
 for i in 65:power.tick(g,g.households.near,.1)

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.mode="foot"
 g.flags={}
 g.switches.sync(g)
 g.mins=770.
 power=g.switches.homes
 var series=g.service_lines.meters
 var homes=g.households
 var h=homes.houses[0]
 var lamp=g.switches.boards[0].light
 print("Meters ",series.size()," home ",h.index," player ",h.player)
 check(h.player and series.has(h.index),"Meter registered")
 var missing=(homes.houses+homes.district.values()).filter(func(plot):return not series.has(plot.index))
 check(missing.is_empty(),"Unconnected house count "+str(missing.size()))
 var panel=series[h.index]+h.frame.basis.z*.63
 panel.y=g.surface_height(panel.x,panel.z)+.035
 var wall=h.frame*Vector3(-1.112,.363,.75)
 visit(wall)
 var rig=power.rigs[h.index]
 check(Layout._open(g,wall,wall),"Clear access to fan")
 check(g.active=="Switchboard" and g.prompt.contains("fan"),"Fan switch reachable, saw "+g.active+" "+g.prompt)
 var initial=rig.rotor.rotation.y
 press()
 check(rig.speed>0. and rig.target==0. and lamp.visible,"E switches off only fan, blades coast")
 wait_for_rotor()
 check(rig.speed==0. and not is_equal_approx(rig.rotor.rotation.y,initial),"Fan comes to rest")
 press()
 press(KEY_X)
 wait_for_rotor()
 check(rig.speed==power.SPEED[3],"Regulator selects fast")
 visit(h.frame*Vector3(-1.112,.363,1.92))
 check(power.nearby(g).is_empty(),"Outside a solid wall")
 visit(panel)
 check(Layout._open(g,panel,panel),"Clear access to supply")
 check(g.active=="Switchboard" and g.prompt.contains("Main switch"),"Meter prompt, saw "+g.active+" "+g.prompt)
 press()
 wait_for_rotor()
 check(not lamp.visible and rig.speed==0. and rig.handle.rotation.x>0.,"Main disconnects light and fan")
 var snapshot=JSON.stringify(g.flags)
 g.flags={}
 g.switches.sync(g)
 g.flags=JSON.parse_string(snapshot)
 g.switches.sync(g)
 check(not lamp.visible and not power.powered(g,h),"Restore cut supply from saved flags")
 visit(h.frame*Vector3(1.04,.36,.82))
 press()
 check(not lamp.visible and not g.flags.get("dark_HOME",false),"Blocked light toggle")
 visit(wall)
 press()
 check(rig.target==0. and not g.flags.get("fan_off_home",false),"Blocked fan toggle")
 visit(panel)
 press()
 wait_for_rotor()
 check(lamp.visible and rig.speed==power.SPEED[3],"Main restores the previous settings")
 var other=homes.houses[1]
 other.light=1
 var post=series[other.index]+other.frame.basis.z*.68
 post.y=g.surface_height(post.x,post.z)+.035
 visit(post)
 press()
 g.households.tick(g,.04)
 check(not power.powered(g,other) and not other.lamp.visible and lamp.visible,"Power stays local to the plot")
 visit(g.START)
 var regional=homes.district.values().filter(func(v):return series.has(v.index))[0]
 var point=regional.frame*Vector3(-1.1,.35,.72)
 visit(point)
 check(power.rigs.has(regional.index) and power.rigs[regional.index].handle.visible,"Regional meter and hall share one circuit")
 press()
 visit(g.START)
 visit(point)
 check(power.rigs[regional.index].speed==0.,"Fan setting persists through unloading")
 check(power.rigs.size()+power.spare.size()<25,"Stream only local fixtures")
 print("Home power failures ",failures.size())
 quit(failures.size())
