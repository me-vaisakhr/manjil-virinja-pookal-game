# Run on the native village and again on the phone web pack with --stream-terrain --phone.
extends SceneTree
var failures=0

func verify(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  push_error(label)

func _initialize():run.call_deferred()
func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.day=1
 var sky=g.atmosphere
 var tile=sky.sky_material.get_shader_parameter("vapour")
 var small=OS.get_cmdline_user_args().has("--phone") or OS.get_cmdline_user_args().has("--safe-gpu") or OS.has_feature("mobile")
 verify(tile.get_width()==(256 if small else 512),"Cloud texture follows the startup budget")
 sky.set_compact(true)
 sky.set_compact(false)
 verify(sky.sky_material.get_shader_parameter("vapour")==tile,"Switching cloud detail keeps the texture")
 g.mins=725.
 g.update_sky()
 var midday=g.sun.light_energy
 var blue=g.sun.light_color.b
 var outside=g.env.tonemap_exposure
 verify(midday>1. and g.water_mat.get_shader_parameter("sky_tint").a==0.,"No warm reflection at midday")
 g.in_house=true
 sky.advance(g,.4)
 var partial_gain=g.env.tonemap_exposure
 sky.interior_gain=0.
 for i in 12:sky.advance(g,1./30.)
 verify(partial_gain>outside and is_equal_approx(partial_gain,g.env.tonemap_exposure),"Indoor adaptation is gradual and independent of frame size")
 sky.advance(g,8.)
 verify(g.env.tonemap_exposure>partial_gain and g.env.tonemap_exposure<outside*1.24,"Indoor exposure settles within its limit")
 g.in_house=false
 sky.advance(g,3.)
 verify(is_equal_approx(outside,g.env.tonemap_exposure),"Outdoor exposure returns after leaving a house")
 g.mins=959.
 g.update_sky()
 verify(sky.cloud>.95 and g.sun.light_energy<midday*.25 and g.water_mat.get_shader_parameter("sky_tint").a==0.,"Clouds attenuate direct sun and warm reflection")
 g.mins=1120.
 g.update_sky()
 var tint=g.water_mat.get_shader_parameter("sky_tint")
 verify(g.sun.light_color.b<blue and tint.r>tint.b and tint.a>.75,"Low sunlight warms the river")
 verify(not g.floodbeds.is_empty() and g.floodbeds[0].material_override.get_shader_parameter("sky_tint")==tint,"Flooded paddies share the river horizon")
 # Find the sun-to-moon handoff from the arc itself.
 var edge=sky.NOON+1440.*acos((-.026-sin(sky.LATITUDE)*sin(sky.DECLINATION))/(cos(sky.LATITUDE)*cos(sky.DECLINATION)))/TAU
 for delta in [-.05,.05]:
  g.mins=edge+delta
  g.update_sky()
  verify(g.sun.light_energy<.001 and g.env.ambient_light_energy>.1,"No flash or blackout at the light handoff %s"%delta)
 g.mins=1439.
 g.update_sky()
 verify(sky.star_gain>.9 and g.water_mat.get_shader_parameter("sky_tint").a==0.,"Clear night restores stars and cool water")
 quit(1 if failures else 0)
