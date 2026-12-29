# Exercise the packed HUD and retained disc without starting a village.
extends SceneTree

class Chart extends "res://atlas.gd":
 var extent=0.
 func _landmarks(h,origin,here,radius,k):
  extent=radius/k
  super._landmarks(h,origin,here,radius,k)

class HUD extends "res://hud.gd":
 var origin=Vector2(150.,300.)
 var obstruction=Vector2.INF
 var alert={"stars":0,"officer":Vector3.ZERO,"radius":10.,"mounted":true,"jeep":Vector3.ZERO}
 func _draw_hud():
  labels.clear()
  lab_marker=obstruction
  atlas._radar(self,origin,90.,alert)

var ok=true
var h=HUD.new()

func _initialize():run.call_deferred()

func check(condition,message):
 if not condition:
  ok=false
  push_error(message)

func draw_disc(visible):
 h.queue_redraw()
 await process_frame
 var a=h.atlas
 check(a.lab_disc.visible==visible,"Wrong retained disc visibility for "+h.g.mode)
 check(a.radar_centre==h.origin and a.radar_radius==90.,"Map hit region changed")

func run():
 h.atlas.free()
 var a=Chart.new()
 h.atlas=a
 h.touch=true
 h.g={"ready_to_play":false,"mode":"foot","pos":Vector3.ZERO,"yaw":0.,"journal":{"target":""},
  "flags":{},"health":{"DOOR":Vector3.ZERO},"inspection":{"active":false},"swimming":{"wet":false}}
 a.preview_origin=Vector2.ZERO
 root.add_child(h)
 if not a.lab_disc:a.install_disc(h)
 var args=OS.get_cmdline_user_args()
 var enabled=args.has("--iphone-start") and args.has("--lab-radar")
 await draw_disc(true)
 var compass=h.labels.duplicate()
 check(not compass.is_empty() and is_equal_approx(a.extent,46.),"Foot compass or projection lost")
 h.g.mode="bike"
 await draw_disc(enabled)
 var draws=a.lab_draws
 var hits=a.lab_retained
 await draw_disc(enabled)
 check(a.lab_draws==draws and a.lab_retained==hits+int(enabled),"Stationary bike redraw")
 check(h.labels==compass and is_equal_approx(a.extent,46.),"Bicycle compass or projection changed")
 check(a.bike_reuse==2*int(enabled) and a.bike_direct==2*int(not enabled),"Separate bicycle and walking counters")
 h.g.pos.x+=.1
 await draw_disc(enabled)
 h.g.yaw=.4
 await draw_disc(enabled)
 check(h.labels!=compass,"Compass did not rotate")
 a.navigator.visible_hint=true
 a.navigator.destination=Vector2.ONE
 a.route.route=PackedVector2Array([Vector2.ZERO,Vector2.ONE])
 await draw_disc(enabled)
 a.route.route[1]=Vector2.RIGHT
 await draw_disc(enabled)
 check(a.lab_draws==draws+4*int(enabled),"Position, yaw or reroute did not invalidate map")
 check(a.bike_draws==4*int(enabled),"Bicycle disc draws")
 if enabled:
  # Use the chase camera's actual interpolation at 24 physics ticks/s.
  # At a standstill the heading keeps changing long after the image settles.
  a.navigator.visible_hint=false
  h.g.yaw=.62
  await draw_disc(true)
  var kept=a.bike_reuse
  for tick in range(1,97):
   h.g.yaw=lerp_angle(h.g.yaw,0.,1.-exp(-3.7/24.))
   if (tick*15)/24!=((tick-1)*15)/24:await draw_disc(true)
  check(a.bike_reuse-kept>=30,"Camera settling prevented reuse")
  var before=a.bike_draws
  var heading=a.lab_key[3]
  for i in range(1,5):
   h.g.yaw=heading+.0002*i
   await draw_disc(true)
  check(a.bike_draws==before+1,"Small turns must accumulate from the last draw")
  h.g.yaw=acos(-.87)-.0001
  await draw_disc(true)
  before=a.bike_draws
  h.g.yaw+=.0002
  await draw_disc(true)
  check(a.bike_draws==before+1,"Compass visibility threshold must invalidate the disc")
 var direct=a.bike_direct
 h.alert.stars=1
 await draw_disc(false)
 check(a.bike_direct==direct+1,"Direct bicycle map was not counted")
 h.alert.stars=0
 h.g.journal.target="School"
 await draw_disc(false)
 h.g.journal.target=""
 h.obstruction=h.origin
 await draw_disc(false)
 h.obstruction=Vector2.INF
 h.origin.y=220.
 await draw_disc(false)
 h.origin.y=300.
 h.g.flags.full_hud=true
 await draw_disc(false)
 h.g.flags.full_hud=false
 h.touch=false
 await draw_disc(false)
 h.touch=true
 await draw_disc(enabled)
 for mode in ["jeep","drive","moto","ride","bus"]:
  h.g.mode=mode
  await draw_disc(false)
  check(is_equal_approx(a.extent,74.),"Driving projection changed")
 h.g.mode="foot"
 await draw_disc(true)
 check(is_equal_approx(a.extent,46.),"Dismount projection changed")
 h.free()
 print("RADAR bicycle enabled=",enabled," passed=",ok)
 quit(0 if ok else 1)
