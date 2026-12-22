extends RefCounted

# The player's cot is across the bedroom, at right angles to the other cots.
const Motion=preload("res://family_sleep.gd")
const FRAME=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(-12.45,0.,26.1))
const MARK=Vector3(1.065,.35,-.32)
const PILLOW=Vector3(0.,1.01,-.77)
const STAND=FRAME*MARK
const DAWN=4.82
const END=9.02
var active=false
var elapsed=0.
var dawn=false
var frozen=false
var lens=0.
var footwear=[]
var staged=false

func begin(g):
 if active:return
 g.arrival.cancel(g)
 if not g.get_meta(&"route_motion",true):
  g.next_day(true)
  return
 g.weather_reaction.clear_pose()
 g.rain_pose_elapsed=0.
 g.actor.velocity=Vector3.ZERO
 g.speed=0.
 frozen=g.jeep.freeze
 g.jeep.freeze=true
 lens=g.cam.fov
 elapsed=0.
 active=true
 dawn=false
 staged=false
 g.hud.queue_redraw()

func _stage(g):
 staged=true
 var m=g.hero
 m.root.show()
 m.grounded=[null,null]
 if m.profile.footwear==2:return
 var skin=m.profile.duplicate()
 skin.footwear=2
 var previous=g.b
 g.b=preload("res://craft.gd").new()
 g.b.anatomical=true
 for i in 2:
  footwear.append(m.feet[i].mesh)
  g.cobble(skin,i*2-1)
  var bare=g.b.flush(m.root)
  m.feet[i].mesh=bare.mesh
  bare.free()
 g.b=previous

func _morning(g):
 if dawn:return
 dawn=true
 g.next_day(true)
 g.households.tick(g,.016)
 g.switches.sync(g)

func tick(g,dt):
 elapsed+=dt
 if elapsed>=END:
  finish(g)
  return
 if elapsed<.24:return
 if not staged:_stage(g)
 if elapsed>=DAWN:_morning(g)
 var u=1.-clampf((elapsed-DAWN-.35)/3.52,0.,1.) if dawn else clampf((elapsed-.32)/3.79,0.,1.)
 Motion.pose(g,g.hero,dt,elapsed,FRAME,MARK,PILLOW,1.,-1.,u,dawn,PI if dawn else PI*.5)
 g.finish_clothes(g.hero)
 # Keep the lens between the interior wall and cot, clear of the swinging door.
 var close=smoothstep(.55,1.,u)
 g.cam.position=Vector3(-9.94,2.54,26.78).lerp(Vector3(-10.46,2.70,26.83),close)
 var target=Vector3(-12.57,1.23,25.29).lerp(Vector3(-12.82,1.23,26.1),close)
 g.cam.look_at(target)
 g.cam.fov=lerpf(53.,39.,close)

func finish(g):
 if not active:return
 active=false
 _morning(g)
 for j in footwear.size():g.hero.feet[j].mesh=footwear[j]
 footwear.clear()
 g.jeep.freeze=frozen
 g.hero.root.transform=Transform3D(Basis(Vector3.UP,-PI*.5).scaled(Vector3.ONE*(g.hero.profile.height/178.)),STAND)
 g.hero.grounded=[null,null]
 g.pose(g.hero,.016,0.)
 g.finish_clothes(g.hero)
 g.cam.fov=lens
 g.update_camera(1.)
 g.update_prompt()
 g.hud.queue_redraw()

func fade():
 return maxf(1.-smoothstep(.24,.56,elapsed) if elapsed>=.24 else smoothstep(0.,.24,elapsed),
  maxf(smoothstep(4.12,4.72,elapsed)*(1.-smoothstep(4.88,5.42,elapsed)),smoothstep(8.77,END,elapsed)))
