extends SceneTree
# Use a clean HOME and --stream-terrain --phone. Optional KADAVU_SHOTS folder.
var g
var errors=0
var folder=OS.get_environment("KADAVU_SHOTS")
func _initialize():run.call_deferred()
func check(ok,what):
 if not ok:
  errors+=1
  printerr("FAIL ",what)
 else:print("PASS ",what)

func shot(label):
 if folder=="" or DisplayServer.get_name()=="headless":return
 g.hud.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder+"/"+label+".png")

func go(p):
 g.leave_vehicle(p)
 g.hero.root.position=p
 g.update_camera(1.)
 g.update_prompt()
 g.update_goal()

func press(code):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 g._unhandled_input(e)

func run():
 root.disable_3d=true
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 await process_frame
 g.test=true
 g.arrival.cancel(g)
 g.day=1
 g.mins=940.
 g.update_sky()
 await physics_frame
 root.disable_3d=false
 go(g.START)
 for j in 12:g._physics_process(1./60.)
 g.left=0.
 check(g.hud.compact(),"compact by default")
 await shot("start")
 press(KEY_F4)
 check(not g.hud.compact(),"F4 details")
 press(KEY_F4)
 check(g.feast.band.members.is_empty() and not g.has_node("Carols"),"no carol board or party")
 var s=g.school
 go(Vector3(-13.,.45,-61.))
 s.tick(g,.1)
 g.update_prompt()
 check(g.active=="Campus" and "Watch" in g.prompt,"outside fence, watch or join")
 press(KEY_E)
 if g.actions.size()!=3:
  printerr(g.prompt,g.actions)
  quit(1)
  return
 await shot("options")
 var existing=s.sim
 g.choose(0)
 for step in 28:g._physics_process(1./60.)
 check(s.watching and s.playing and s.sim.controlled==-1 and (not existing or existing==s.sim),"spectator keeps live match")
 await shot("match")
 press(KEY_ESCAPE)
 check(not s.watching and not s.playing and s.sim and g.hero.root.visible,"return to fence without resetting match")
 press(KEY_E)
 g.choose(0)
 press(KEY_E)
 check(s.playing and not s.watching and s.sim.controlled>=0,"E takes control")
 press(KEY_ESCAPE)
 g.weather_amount=.6
 g.raining=true
 for i in 80:s.tick(g,.1)
 g.update_prompt()
 press(KEY_E)
 g.choose(0)
 press(KEY_E)
 g._physics_process(.033)
 check(s.playing and s.pitch.field=="Football" and s.sim.controlled>=0,"wet football takeover")
 press(KEY_ESCAPE)
 g.mins=1021.
 g.update_sky()
 go(Vector3(-74.,0.,-11.))
 if g.stream_terrain:await g.survey.stream(g)
 g.hero.root.rotation.y=0.
 g.yaw=0.
 g.pitch=.04
 g.update_camera(1.)
 g.in_house=false
 g.rain_cover.collect(g)
 var h=g.health
 check(g.raining and h.exposed(g),"open road exposure")
 for i in 100:h.tick(g,1.)
 check(h.until>0.,"cold starts after soaking")
 g.left=0.
 h.delay=.05
 h.tick(g,.1)
 h.pose(g,g.hero)
 check(h.sneeze>0.,"sneeze")
 var old=h.snapshot()
 h.until=0.
 h.restore(JSON.parse_string(JSON.stringify(old)))
 check(h.until==old.until,"symptoms persist")
 g.day+=1
 h.tick(g,.01)
 check(h.until>0.,"cold on second day")
 g.day+=1
 g.mins+=2.
 h.tick(g,.01)
 check(h.until==0.,"cold expires")
 g.day=2
 g.mins=932.
 g.update_sky()
 h.restore(old)
 g.left=0.
 g.cam.position=Vector3(-73.,1.91,-11.2)
 g.cam.look_at(Vector3(-74.,1.68,-20.))
 await shot("hospital")
 go(h.DOOR)
 check(g.active=="Hospital","hospital interaction")
 press(KEY_E)
 g.choose(0)
 check(h.until==0. and h.immune>0.,"free treatment")
 press(KEY_F6)
 check(g.actions.size()>2 and "New Year" in g.dialogue,"New Year menu")
 g.choose(1)
 check(g.hud.atlas.pin_name=="Kadavu Hospital","dispensary guidance")
 press(KEY_M)
 await shot("map")
 press(KEY_M)
 go(g.START)
 if g.stream_terrain:await g.survey.stream(g)
 g.yaw=0.
 g.pitch=.08
 g.update_camera(1.)
 g.atmosphere.rate=1
 g.feast.menu()
 g.choose(0)
 check(g.feast.festival_day==3 and g.mins>1437.,"countdown")
 for j in 124:
  g.atmosphere.advance(g,.1)
  g.feast.tick(.1)
 g.update_sky()
 check(g.day==3 and g.feast.celebration>0. and g.atmosphere.rate==1,"celebration and clock restored")
 for i in 10:g._physics_process(.033)
 await shot("newyear")
 print("VILLAGE CHECKS FAILED ",errors)
 quit(1 if errors>0 else 0)
