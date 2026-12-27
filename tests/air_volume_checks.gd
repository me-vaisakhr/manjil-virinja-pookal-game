extends SceneTree
const Air=preload("res://air_volume.gd")
var fails=0
func check(ok,label):
 if ok:print("PASS ",label)
 else:
  fails+=1
  push_error(label)
func _initialize():run.call_deferred()
func run():
 var dawn=Air.profile(.22,0.,0.,true)
 var dusk=Air.profile(.22,0.,0.,false)
 var noon=Air.profile(.96,0.,0.,true)
 var rain=Air.profile(.22,1.,1.,true)
 var night=Air.profile(-.5,0.,0.,true)
 check(dawn.x>noon.x*3.,"Moist dawn has more extinction than midday")
 check(dawn.x>dusk.x,"Morning valley mist exceeds evening humidity")
 check(dawn.y>.015 and noon.y==0.,"Low sunlight activates scattering without midday glare")
 check(rain.y==0. and rain.z>dawn.z,"Clouds extinguish shafts and deepen the mist")
 check(night.y==0.,"No solar shafts at night")
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 var a=g.atmosphere.air
 check(a.crowns.size()>35 and g.air_crowns.size()>20,"Real palm and broadleaf crown positions are registered")
 check(a.shadow.get_width()==Air.SIZE and a.shadow.get_height()==Air.SIZE,"Fixed small shadow field")
 check(a.panel.mesh is QuadMesh and a.panel.get_parent()==g.cam,"One camera-local atmospheric draw")
 check(a.panel.cast_shadow==0 and a.panel.layers==Air.LAYER,"Overlay cannot cast shadows and has its own cull layer")
 g.mins=410.
 g.cam.position=Vector3(-9.,2.,29.)
 g.atmosphere.set_compact(false)
 g.update_sky()
 a.present(g)
 check(a.panel.visible and a.scatter>.01,"Outdoor sunrise enables atmosphere in full mode")
 var total=0.
 var peak=0.
 for y in range(0,Air.SIZE,2):
  for x in range(0,Air.SIZE,2):
   var v=a.image.get_pixel(x,y).r
   total+=v
   peak=maxf(v,peak)
 check(total>4. and peak>.3,"Projected real crowns create nonuniform shadows")
 var n=a.rebuilds
 var tex=a.shadow
 a.present(g)
 check(a.rebuilds==n,"Stationary camera reuses the canopy field")
 g.cam.position+=Vector3(12.,0.,0.)
 a.present(g)
 check(a.rebuilds==n+1 and a.shadow==tex,"Movement refreshes the same texture without allocating one")
 g.in_house=true
 a.present(g)
 check(not a.panel.visible,"No outdoor volume inside houses")
 g.in_house=false
 var env=Environment.new()
 g.cam.environment=env
 a.present(g)
 check(not a.panel.visible,"Underwater or custom camera environment excludes atmosphere")
 g.cam.environment=null
 g.atmosphere.set_compact(true)
 g.update_sky()
 check(not a.panel.visible and g.env.fog_height_density>0.,"Compact mode retains fog with no screen pass")
 g.atmosphere.set_compact(false)
 g.update_sky()
 check(a.panel.visible and g.env.fog_height_density==0.,"Full mode resumes without reallocating the target")
 g.mins=959.
 g.update_sky()
 check(a.scatter<.001 and a.humidity>.01,"Actual monsoon weather suppresses shafts and thickens haze")
 g.mins=725.
 g.update_sky()
 check(not a.panel.visible and a.scatter==0.,"Clear midday skips the extra draw")
 quit(fails)
