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
 g.check_old_position=false
 g.pos=p
 g.actor.position=p
 g.actor.velocity=Vector3.ZERO
 g.speed=0.
 g.hero.root.position=p
 g.households.tick(g,.05)
 g.update_prompt()

func send_key(key):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=key
 g._unhandled_input(e)

func press(key=KEY_E):
 send_key(key)
 if not power.motion:return
 var action=power.motion
 var h=action.house
 var on=power.powered(g,h)
 var samples=0
 var changes=0
 var previous=on
 var error=0.
 for i in 160:
  g._physics_process(1./60.)
  if not power.motion:break
  var live=power.powered(g,h)
  if previous!=live:changes+=1
  previous=live
  if action.time<power.CONTACT:
   check(live==on and not action.latched,"No power change before contact")
  elif action.time<=power.RELEASE:
   var tip=action.part.to_global(Vector3.BACK*(.098 if action.main else (-.03 if action.adjust else -.051)))
   var center=g.hero.hands[action.hand].to_global(Vector3.DOWN*.052)
   error=maxf(error,center.distance_to(tip))
   check((g.hero.head.global_position-tip).dot(action.normal)>.22,"Head clear of control")
   samples+=1
 check(not power.motion and g.hand_anim<=0.,"Hand released")
 check(samples>=9 and action.latched,"Reach, operate and release "+str(action.part.name))
 check(error<.053,"Hand to grip distance "+str(error))
 if action.main:check(changes==1,"Single mains change during the lever stroke")
 g.update_prompt()

func wait_for_rotor():
 for i in 65:power.tick(g,g.households.near,.1)

# Inspect the rendered materials and additive halo, not just the switch flag.
func porch(h,on):
 var fixture=g.feast.yard.eaves.get(h.index)
 if not fixture or fixture.halo.is_visible_in_tree()!=on:return false
 if fixture.halo.global_position.distance_squared_to(h.frame.origin)>1.:return false
 for mesh in [fixture.star,fixture.bulbs]:
  if not mesh.is_visible_in_tree():return false
  if (mesh.get_active_material(0).shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED)!=on:return false
 return true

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
 var panel=series[h.index]+h.frame.basis.z*.42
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
 g.mins=279.
 g.update_sky()
 visit(panel)
 var other=homes.houses[1]
 check(porch(h,true) and porch(other,true),"Both houses illuminated at 4:39 AM")
 check(Layout._open(g,panel,panel),"Clear access to supply")
 check(g.active=="Switchboard" and g.prompt.contains("Main switch"),"Meter prompt, saw "+g.active+" "+g.prompt)
 send_key(KEY_E)
 check(not power.motion.is_empty(),"Begin reach at the porch")
 if power.motion:power.approach(g,1./60.,Vector3.RIGHT)
 check(not power.motion and power.powered(g,h) and rig.handle.rotation.x<0.,"Leaving early keeps supply on")
 g.update_prompt()
 press()
 check(porch(h,false) and porch(other,true),"Main cuts only this star, bulbs and halo immediately")
 wait_for_rotor()
 g.update_sky()
 check(g.lantern.light_energy==0.,"Night fill stays off at the disconnected porch")
 check(not lamp.visible and rig.speed==0. and rig.handle.rotation.x>0.,"Main disconnects light and fan")
 g.flags.lamp=true
 g.update_life(.01)
 check(g.lamp_flame.is_visible_in_tree() and g.lit_lamp.light_energy>0.,"Oil light works without mains")
 var path="user://test-home-power.json"
 g.save_game(path)
 g.flags={}
 g.switches.sync(g)
 check(porch(h,true),"Reconnecting restores the decorations")
 g.load_game(path)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 check(porch(h,false),"Reload restores the unlit porch")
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
 check(porch(h,true) and g.lantern.light_energy>0.,"Main restores porch lighting")
 other.light=1
 var post=series[other.index]+other.frame.basis.z*.68
 post.y=g.surface_height(post.x,post.z)+.035
 visit(post)
 press()
 g.households.tick(g,.04)
 check(not power.powered(g,other) and not other.lamp.visible and lamp.visible,"Power stays local to the plot")
 check(porch(other,false) and porch(h,true),"Neighbour meter controls its own lights")
 visit(other.frame*Vector3(1.08,.36,.84))
 check("Main switch off" in g.prompt,"Neighbour light switch reports disconnected supply")
 visit(g.START)
 g.update_sky()
 check(g.lantern.light_energy>0. and porch(other,false),"Night fill returns away from the unpowered house")
 var regional=homes.district.values().filter(func(v):return series.has(v.index))[0]
 var point=regional.frame*Vector3(-1.1,.35,.72)
 visit(point)
 check(power.rigs.has(regional.index) and power.rigs[regional.index].handle.visible,"Regional meter and hall share one circuit")
 press()
 visit(g.START)
 visit(point)
 check(power.rigs[regional.index].speed==0.,"Fan setting persists through unloading")
 check(power.rigs.size()+power.spare.size()<25,"Stream only local fixtures")
 g.next_day()
 check(not power.powered(g,other) and power.powered(g,h) and porch(other,false),"Rest preserves individual breakers")
 check(g.flags.get("regulator_home",0)==3 and g.flags.get("fan_off_"+regional.key,false),"Rest preserves regulator and fan switches")
 print("Home power failures ",failures.size())
 quit(failures.size())
