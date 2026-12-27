extends RefCounted
# The west edge belongs to Gopi. Keep every seat and its egress clear
# of his walking path. Use the same height and radius as the built plinth.
const HUB=Vector3(8.,0.,-5.)
const U=Vector3.UP
var seated=false
var bench=false
var getting_up=false
var blend=0.
var reader=0.
var entry=Vector3.ZERO
var outward=Vector3.BACK
var azimuth=0.
var old_pitch=.3
var old_yaw=0.
var spot=Vector3.ZERO
func setup(_g):pass

# The stone cap ends at 2.35 m. A shorter thigh needs a seat closer
# to its outer edge to keep the shins and cloth clear.
func _seat_radius(m):
 return clampf(2.54-.31*m.root.scale.y,2.21,2.29)

func prompt(g):
 if g.mode!="foot" or g.swimming.wet or not g.board.is_empty():return false
 var d=(g.pos-HUB)*Vector3(1,0,1)
 if d.length()>3.95 or d.length()<1.65 or d.normalized().x<-.63:return false
 var next=HUB+d.normalized()*_seat_radius(g.hero)+U*.58
 for w in g.walker:
  if w.m.root.visible and next.distance_squared_to(w.m.root.position)<.84:return false
 g.active="Aal"
 g.prompt="Sit on the aal thara"
 return true

func interact(g):
 if seated or not prompt(g):return
 entry=g.actor.position
 outward=((entry-HUB)*Vector3(1,0,1)).normalized()
 spot=HUB+outward*_seat_radius(g.hero)+U*.58
 old_yaw=g.yaw
 old_pitch=g.pitch
 azimuth=atan2(-outward.x,-outward.z)
 seated=true
 bench=false
 getting_up=false
 blend=0.
 g.resting=false
 g.speed=0.
 g.actor.velocity=Vector3.ZERO
 g.mode="sit"
 g.hero.root.rotation.y=azimuth
 g.message("A moment in the shade.  E   Get up"+("     Q   Talk to Gopi" if company(g) else ""))

func company(g):
 return not bench and g.cast[4].root.visible and g.cast[4].root.position.distance_to(HUB)<3.8
func talk(g):
 if not seated or g.mode!="sit" or not company(g) or getting_up:return false
 var line="See those white wings above the rice? Watch where they land. You'll hardly see the birds in the mud."
 if g.raining:line="If it keeps pouring, they'll have to open the sluice. Ask Leela down at the fields."
 elif g.fruit>0:line="Saving that mango for the squirrel? Look on the far side of this tree."
 elif g.mins>960:line="Evening show at six thirty. Look at the two new posters in Rajan’s shop."
 g.menu("Gopi   ·   Aal thara\n“"+line+"”",[["Keep watching the road",g.stay]])
 return true

func sit_bench(g,p):
 entry=g.actor.position
 old_yaw=g.yaw
 old_pitch=g.pitch
 # The slatted seat has an 8 cm section centred 53 cm above ground.
 spot=p+Vector3(.075,.57,0.)
 azimuth=-PI/2
 outward=Vector3.RIGHT
 seated=true
 bench=true
 getting_up=false
 blend=0.
 g.actor.velocity=Vector3.ZERO

func stand(g):
 if blend<.02:_leave(g)
 else:getting_up=true

func _leave(g):
 seated=false
 getting_up=false
 g.leave_vehicle(entry)
 bench=false
 g.resting=false
 g.hero.root.rotation.y=azimuth

# Interpolate the pelvis and joint bends together. Keep the feet in front
# of the raised rim as the body sinks onto it.
func _lower(g,m,w,hip):
 preload("res://action_pose.gd").sit(g,m,w,hip,getting_up and m.root==g.hero.root)
 g.finish_clothes(m)

func _on_bench(g,m):
 # Approach the edge first. The feet stay in front of the seat as the
 # hips travel back. Reversing the clock also works halfway through.
 var h=m.root.scale.y
 var forward=Vector3.RIGHT
 var stance=spot+forward*(.35*h)
 stance.y=g.surface_height(stance.x,stance.z)
 var approach=smoothstep(0.,.40,blend)
 var down=smoothstep(.34,.955,blend)
 var origin=entry.lerp(stance,approach)
 g.actor.position=origin.lerp(spot,down)
 m.root.position=g.actor.position
 var pelvis=(origin+U*.758*h).lerp(spot+U*.101*h,down)
 _lower(g,m,down,pelvis)
 if blend<.4:
  for i in 2:
   var step=smoothstep(i*.184,i*.184+.216,blend)
   var at=entry.lerp(stance,step)
   at.y=g.surface_height(at.x,at.z)
   var lift=sin(PI*step)*minf(.071,entry.distance_to(stance)*.28)
   at+=U*(.061*h+lift)+Vector3.BACK*h*(i*2.-1.)*.115
   g.plant(m,i,at,forward)
  g.finish_clothes(m)

func tick(g,dt):
 if seated and g.mode!="sit":
  seated=false
  bench=false
 if seated:
  blend=move_toward(blend,0. if getting_up else 1.,dt*(1.015 if bench else 1.33))
  var w=smoothstep(0.,1.,blend)
  if bench:_on_bench(g,g.hero)
  else:
   g.actor.position=entry.lerp(spot,w)
   g.hero.root.position=g.actor.position
   var stature=g.hero.root.scale.y
   _lower(g,g.hero,w,g.actor.position+U*(lerpf(.758,.101,w)*stature))
  if getting_up:
   g.yaw=lerp_angle(g.yaw,old_yaw,1.-exp(-5.*dt))
   g.pitch=lerpf(g.pitch,old_pitch,1.-exp(-5.*dt))
   if blend<=0.:_leave(g)
  elif blend<1. and not bench:
   g.yaw=lerp_angle(g.yaw,azimuth+PI-.52,1.-exp(-6.*dt))
   g.pitch=lerpf(g.pitch,.18,1.-exp(-5.*dt))
 if g.staff_jobs.workers.is_empty():return
 var m=g.cast[4]
 if not m.root.visible or g.pos.distance_squared_to(HUB)>1600.:reader=0.;return
 var s=g.staff_jobs.workers[4]
 var task=g.staff_jobs.TASKS[4][s.step]
 var sitting=s.ready and s.tea<=0. and s.step!=2 and s.elapsed<task[1]-.86 and not g.raining
 reader=move_toward(reader,1. if sitting else 0.,dt*1.27)
 if reader<=0.:return
 var w=smoothstep(0.,1.,reader)
 var radial=((m.root.position-HUB)*Vector3(1,0,1)).normalized()
 var hip=m.root.position+U*.79*m.root.scale.y
 var target=HUB+radial*_seat_radius(m)+U*(.58+.101*m.root.scale.y)
 _lower(g,m,w,hip.lerp(target,w))
 if s.item.visible:
  s.item.position+=m.root.global_basis.inverse()*(target-hip)*w+U*.075*w
  for j in 2:
   g.grasp(m,j,s.item.to_global(Vector3((2*j-1)*.226,-.066,.016)),1.)
