extends RefCounted

# A single moving take. The normal camera, weather and walking pose still run
# underneath it, so skipping leaves the same view as playing the last frame.
const Watch=preload("res://watch_glance.gd")
const UP=Vector3.UP
const MASK=1|2|4|32
var active=false
var elapsed=0.
var duration=4.8
var wide=false
var start=Vector3.ZERO
var watch=Watch.new()
var pose=[]
var chase:Transform3D
var lens=0.
var shown=false

func _available(g):
 return (g.mode=="foot" and g.board.is_empty() and not g.use_view and not g.in_house
  and g.hero.root.visible and g.view_dist>1.2 and not g.swimming.wet
  and not g.school.playing and g.feast.scene_time<0. and g.dialogue==""
  and not g.frozen and not g.viewer and not g.show_map and not g.help)

func begin(g)->bool:
 cancel(g)
 # Avoid a second, unrelated set of distant materials on the first playable frame.
 if "distance_lod" in g and g.distance_lod.web and (g.distance_lod.safe or g.distance_lod.phone):return false
 if not g.get_meta(&"route_motion",true) or not _available(g):return false
 start=g.actor.position
 if g.room_for(start)!="":return false
 # The tea-shop approach is laid out for the new-game camera. A restored
 # position gets a dolly on the existing, collision-tested sight line.
 wide=start.distance_to(g.START)<.36 and absf(angle_difference(.62,g.yaw))<.24 and absf(g.pitch-.34)<.18
 duration=4.8 if wide else 2.35
 elapsed=0.
 active=true
 tick(g,0.)
 return active

func restore(g):
 if not shown:return
 # Rain runs after physics. Unwind that transient layer first.
 if g.weather_reaction.joints:g.weather_reaction.clear_pose()
 for part in pose:
  if is_instance_valid(part[0]):part[0].transform=part[1]
 pose.clear()
 g.cam.global_transform=chase
 g.cam.fov=lens
 shown=false

func cancel(g):
 restore(g)
 active=false

func _greet(g,m,w):
 # Short open-palm greeting to the road. Aim the wrist first, then
 # roll the palm toward the passer-by without stretching the elbow.
 var shoulder=m.arms[1].global_position
 var wrist=m.root.to_global(Vector3(.365,1.461,-.282))
 var scale=m.root.global_basis.get_scale().x
 var frame=m.root.global_basis.orthonormalized()
 var elbow=g.limb_joint(shoulder,wrist,frame*Vector3(.9,-1.,.1),.284*scale,.23*scale)
 var palm=m.hands[1].global_basis.orthonormalized()
 g.aim_down(m.arms[1],elbow-shoulder,scale,w)
 g.aim_down(m.fore[1],wrist-elbow,scale,w)
 var greeting=frame*Basis(UP,-.93)*Basis(Vector3.BACK,PI+.14*sin(elapsed*11.))
 m.hands[1].global_basis=palm.slerp(greeting,w).scaled(Vector3.ONE*scale)

func _gesture(g):
 var m=g.hero
 for part in [m.head,m.arms[1],m.fore[1],m.hands[1]]:
  pose.append([part,part.transform])
 var t=elapsed if wide else elapsed+1.88
 var w=smoothstep(1.93,2.53,t)*(1.-smoothstep(3.1,3.72,t))
 var look=smoothstep(1.32,2.45,t)*(1.-smoothstep(3.71,4.15,t))
 m.head.rotation.y-=.47*look
 # Leave occupied hands and the monsoon shielding gesture alone.
 if g.raining or not Watch.available(g) or w<=0.:return
 if Watch.worn(g):
  # Reuse the same wrist-to-eye IK as the playable watch. This private
  # instance never toggles the HUD or modifies the player's watch timer.
  watch.weight=w
  watch.tick(g,0.)
 else:
  _greet(g,m,w)
  m.head.rotation.x-=.14*w*(.5+.5*sin(8.*t))
  m.head.rotation.z+=.09*w

func _compose(g,anchor):
 var t=elapsed
 var scale=g.hero.profile.height/178.
 var pivot=anchor+UP*1.43*scale
 var eye:Vector3
 var aim:Vector3
 var handoff:float
 var close=0.
 if wide:
  # Follow the tiled roofs towards the bridge, drop over the empty
  # headroom of the main road, then arc round the watch-side shoulder.
  var budget=.75 if g.distance_lod.light_mode else 1.
  var u=sin(minf(1.,t/3.06)*PI*.5)
  var near=Vector3(1.28,1.51*scale,-1.13)
  var aerial=(Vector3(-10.,23.,-21.)*budget).bezier_interpolate(
   Vector3(5.,21.,-15.)*budget,Vector3(3.17,2.37,-2.44),near,u)
  var boom=chase.origin-anchor
  var arc=smoothstep(2.81,duration,t)
  var azimuth=lerp_angle(atan2(near.x,near.z),atan2(boom.x,boom.z),arc)
  handoff=smoothstep(3.35,duration,t)
  var reach=lerpf(Vector2(near.x,near.z).length(),Vector2(boom.x,boom.z).length(),handoff)
  eye=anchor+aerial-near+Vector3(sin(azimuth)*reach,lerpf(near.y,boom.y,handoff),cos(azimuth)*reach)
  close=smoothstep(.75,2.67,t)*(1.-handoff)
  aim=pivot-UP*(.17*scale*close)+Vector3(13.,-.58,7.)*budget*(1.-smoothstep(0.,.82,u))
 else:
  handoff=smoothstep(.25,duration,t)
  close=1.-handoff
  eye=chase.origin.lerp(pivot,.31*close)
  aim=pivot-UP*.11*scale*close
 # Probe the whole line during the low pass, including moving vehicles.
 # High above the rooftops intervening leaves are part of the reveal.
 var line=eye-aim
 if line.length()<8.:
  var clear=g.sight.reach(g,aim,line.normalized(),line.length(),MASK)
  if clear<.79:
   cancel(g)
   return
  eye=aim+line.normalized()*clear
 var frame=Transform3D(Basis.looking_at(aim-eye,UP),eye)
 g.cam.global_transform=frame.interpolate_with(chase,smoothstep(.86,1.,handoff))
 g.cam.fov=lerpf(lens,43. if wide else 51.,close)

func tick(g,dt):
 if not active:return
 restore(g)
 elapsed=minf(duration,elapsed+dt)
 if elapsed>=duration or not _available(g) or start.distance_to(g.actor.position)>.52:
  cancel(g)
  return
 chase=g.cam.global_transform
 lens=g.cam.fov
 shown=true
 _gesture(g)
 _compose(g,g.actor.position)
