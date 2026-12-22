extends SceneTree
const Arrival=preload("res://village_arrival.gd")
var shot=Arrival.new()
var problems=0
var g

func _initialize():run.call_deferred()
func check(ok,reason):
 if ok:return
 if problems<18:printerr("FAIL ",reason)
 problems+=1

func place(point):
 g.actor.position=point
 g.hero.root.position=point
 g.hero.root.show()
 g.pose(g.hero,.016,0.)
 g.update_camera(1.)

func sample(low,rate):
 g.distance_lod.light_mode=low
 place(g.START)
 var view=g.cam.global_transform
 var lens=g.cam.fov
 var dress=g.hero.profile.duplicate(true)
 var initial=[g.actor.position,g.hero.root.transform,g.yaw,g.pitch,g.dist,g.view_dist]
 check(shot.begin(g) and shot.wide,"missing opening view")
 var prev=g.cam.global_transform
 check(prev.origin.y>16. and prev.origin.y<27.,"aerial height")
 var speed=0.
 var turn=0.
 var seen=false
 for i in ceili(rate*4.8)+1:
  var dt=1./rate
  shot.restore(g)
  check(g.cam.global_transform.is_equal_approx(view) and g.cam.fov==lens,"view feedback")
  g.pose(g.hero,dt,0.)
  g.update_camera(dt)
  view=g.cam.global_transform
  shot.tick(g,dt)
  var frame=g.cam.global_transform
  var travel=prev.origin.distance_to(frame.origin)
  var angle=prev.basis.z.angle_to(frame.basis.z)
  check(frame.is_finite(),"invalid camera")
  speed=maxf(speed,travel*rate)
  turn=maxf(turn,angle*rate)
  if travel>.001:
   var sweep=g.sight.reach(g,prev.origin,prev.origin.direction_to(frame.origin),travel,Arrival.MASK)
   check(sweep+.001>=travel,"camera crossed scenery "+str(frame.origin))
  if shot.elapsed>2.5 and shot.elapsed<3.05:
   var head=g.hero.head.global_position
   var wrist=g.hero.hands[1].global_position
   var face=g.hero.root.to_local(frame.origin)
   check(face.z<-.68 and absf(face.x)<1.6 and g.cam.is_position_in_frustum(head) and g.cam.is_position_in_frustum(wrist),"watch composition")
   check(g.hero.root.to_local(wrist).y>1.15 and g.hero.head.rotation.x<-.48,"missed watch glance")
   seen=true
  if not shot.active:
   check(shot.elapsed>=4.8 and travel<.04 and angle<.013,"handoff jump at "+str(shot.elapsed))
   break
  prev=frame
 print("Low detail ",low," peak m/s ",speed," peak turn rad/s ",turn)
 check(speed<28. and turn<2.6 and seen,"abrupt camera or no watch")
 check(not shot.active and g.cam.global_transform==view and g.cam.fov==lens,"exact handoff")
 check(initial==[g.actor.position,g.hero.root.transform,g.yaw,g.pitch,g.dist,g.view_dist] and dress==g.hero.profile,"saved state or apparel changed")
 check(g.glance.remaining==0. and g.glance.weight==0.,"watch HUD changed")

func integrated():
 place(g.START)
 var before=g.game_time
 var minute=g.mins
 g.intro_pending=true
 for i in 150:
  g._physics_process(1./30.)
  if i==2:check(g.arrival.active and g.cam.position.y>15.,"first playable frame")
  if i==100:check(g.arrival.active and g.cam.position.y<2.,"approach on live street")
 check(g.game_time>before+4.8 and g.mins>minute,"simulation paused")
 check(not g.arrival.active and not g.intro_pending and g.cam.fov==61.,"normal controls restored")
 g.intro_pending=true
 g._physics_process(1./60.)
 var e=InputEventScreenTouch.new()
 e.pressed=true
 g._unhandled_input(e)
 check(not g.arrival.active and g.cam.position.y<4.,"touch skip")

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.raining=false
 g.set_meta(&"route_motion",false)
 place(g.START)
 check(not shot.begin(g),"reduced motion")
 g.set_meta(&"route_motion",true)
 sample(false,60)
 sample(true,30)
 integrated()
 g.raining=true
 var head=g.hero.head.transform
 check(shot.begin(g),"rainy start")
 shot.tick(g,2.7)
 for i in 5:g.weather_reaction.tick(g,.2)
 shot.cancel(g)
 check(head==g.hero.head.transform and g.weather_reaction.joints.is_empty(),"rain pose retained after skip")
 g.raining=false
 g.apply_appearance(g.Looks.preset(2))
 place(g.START)
 var view=g.cam.global_transform
 var m=g.hero
 var arms=[m.head.transform,m.arms[1].transform,m.fore[1].transform,m.hands[1].transform]
 check(shot.begin(g),"alternate outfit")
 shot.tick(g,2.77)
 check(m.root.to_local(m.hands[1].global_position).y>1.4,"open palm")
 shot.cancel(g)
 check(g.cam.global_transform==view and arms==[m.head.transform,m.arms[1].transform,m.fore[1].transform,m.hands[1].transform],"input skip restoration")
 place(Vector3(0.,.04,29.))
 check(shot.begin(g) and not shot.wide and g.cam.position.y<4.,"restored outdoors")
 shot.cancel(g)
 place(g.house_sites[1]+Vector3.UP*.35)
 check(not shot.begin(g),"indoor save")
 g.use_view=true
 place(g.START)
 check(not shot.begin(g),"first person")
 print("Village arrival failures ",problems)
 quit(int(problems>0))
