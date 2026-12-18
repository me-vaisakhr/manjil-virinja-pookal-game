extends "res://groves_checks.gd"

func step(dt):
 g.game_time+=dt
 orchard.tick(g,dt)
 g.pose(g.hero,dt,0.)
 g.finish_clothes(g.hero)
 orchard.animate(g,dt)

func run():
 root.add_child(g)
 g.setup()
 orchard.setup(g)
 await physics_frame
 await physics_frame
 var tree=orchard.orchards[0]
 var fruit=tree.crop[1]
 var radial=((fruit.at-tree.center)*Vector3(1,0,1)).normalized()
 var prev=g.hero
 for h in [108,178,190]:
  var profile=preload("res://identity.gd").preset(13 if h==108 else 0)
  profile.height=h
  var m=g.person(Vector3.ZERO,Color.WHITE,Color.WHITE,0,false,0.,profile)
  g.hero=m
  for lob in [false,true]:
   for hz in [30,60,120]:
    var dt=1./hz
    g.game_time=0. # Identical gust phase at each simulation rate
    orchard.reset()
    orchard.fall_timer=900.
    var p=tree.center+radial*3.35
    p.y=g.surface_height(p.x,p.z)+.03
    move(p)
    m.root.rotation.y=atan2(radial.x,radial.z)
    orchard.interact(g)
    for i in tree.crop.size():
     if is_same(orchard.target,fruit):break
     orchard.control(g,KEY_TAB)
    orchard.high_arc=lob
    var initial=m.hands[0].mesh
    var orig=m.hands[1].mesh
    var max_err=0.
    var pick_error=999.
    var low=0.
    for i in roundi(1.6*hz):
     step(dt)
     if orchard.phase=="pick":pick_error=minf(pick_error,orchard.pick_at.distance_to(orchard._hand(m)))
     if orchard.phase=="aim":
      max_err=maxf(max_err,orchard.stone.position.distance_to(orchard._hand(m)))
      if orchard.clock>.31 and low==0.:low=m.hips.global_position.y
    var pointing=-m.hands[0].global_basis.y.normalized().dot((fruit.at-m.hands[0].global_position).normalized())
    check(m.hands[0].mesh!=initial and pointing>.997 and m.hips.global_position.y<low-.006,"lead hand points to fruit and knees load with power")
    orchard.power=.5
    orchard.trim=-orchard.crosswind
    orchard.control(g,KEY_E)
    var last=orchard._hand(m)
    var w=m.hands[1].global_position
    var max_vel=0.
    var peak_elbow=0.
    var el=m.fore[1].global_position
    var closest=10.
    var peak_wrist=0.
    var drop=0.
    var ahead=0.
    var min_over=10.
    var peak_hip=0.
    var current_flex=0.
    var released=false
    var lift=0.
    var split=0.
    var stride_start=m.root.to_local(m.feet[0].global_position)
    var contact=Vector3.INF
    var drift=0.
    var min_drive_speed=INF
    var rear_lift=0.
    var return_lift=0.
    for i in 200:
     step(dt)
     var pos0=orchard._hand(m)
     var wrist=m.hands[1].global_position
     var v=(pos0-last)/dt
     var wrist_local=m.root.to_local(wrist)
     var elbow_local=m.root.to_local(m.fore[1].global_position)
     var shoulder=m.root.to_local(m.arms[1].global_position)
     var hip=m.root.to_local(m.hips.global_position)
     var lead=m.root.to_local(m.feet[0].global_position)
     var chest=m.root.to_local(m.arms[1].global_position)-m.root.to_local(m.arms[0].global_position)
     var belt=m.root.to_local(m.legs[1].global_position)-m.root.to_local(m.legs[0].global_position)
     split=maxf(split,atan2(-belt.z,belt.x)-atan2(-chest.z,chest.x))
     lift=maxf(lift,lead.y-stride_start.y)
     if (i+1)*dt>=.31:
      if not contact.is_finite():contact=lead
      drift=maxf(drift,lead.distance_to(contact))
     if (i+1)*dt>=orchard.RELEASE-.07:min_drive_speed=minf(min_drive_speed,v.length()*178./h)
     if orchard.phase=="throw" and orchard.clock>.144:
      peak_wrist=maxf(peak_wrist,wrist_local.y)
      drop=maxf(drop,peak_wrist-wrist_local.y)
      min_over=minf(min_over,wrist_local.y-shoulder.y)
      ahead=maxf(ahead,wrist_local.z-elbow_local.z)
      peak_hip=maxf(peak_hip,hip.z)
      current_flex=maxf(current_flex,m.hands[1].rotation.x)
      max_err=maxf(max_err,orchard.stone.position.distance_to(pos0))
     var wv=(wrist-w)/dt
     closest=minf(closest,pos0.distance_to(m.head.to_global(Vector3(0,.14,0)))*178./h)
     peak_elbow=maxf(peak_elbow,m.fore[1].global_position.distance_to(el)/dt)
     max_vel=maxf(max_vel,v.length())
     if orchard.phase=="flight":
      released=true
      var launch=orchard.velocity
      var extension=rad_to_deg((wrist_local-elbow_local).angle_to(shoulder-elbow_local))
      var lead_cm=(elbow_local.z-wrist_local.z)*100.
      check(lift>.061 and stride_start.z-contact.z>.24 and split>.46,"plant after a raised step, pelvis leads shoulders")
      check(lead_cm>3. and extension>143. and min_drive_speed>2.8,"wrist passes elbow and carries forward through release")
      check(orchard.busy() and orchard.following_shot(),"shot owns movement and prompts until follow-through")
      # Measure the release tangent using the same 1/120 s window even
      # for 30 Hz tests. A longer interval includes the elbow drive.
      var body=m.body.transform
      var saved=[]
      var rig=[m.head,m.hips]+m.arms+m.fore+m.hands+m.legs+m.knees+m.feet
      for node in rig:saved.append(node.transform)
      var sample=1./120.
      orchard.motion.drive_throw(g,m,fruit.at,orchard.RELEASE-sample,.5,lob,launch)
      var tangent=(pos0-orchard._hand(m))/sample
      m.body.transform=body
      for k in rig.size():rig[k].transform=saved[k]
      orchard.motion.release_hands()
      print("drop=%.4f above=%.4f elbow_lead=%.4f wrist_release=%.4f fingertip_speed=%.4f"%[drop,min_over,ahead,wrist_local.y,tangent.length()])
      check(drop<.035 and min_over>.14 and ahead>.118 and wrist_local.y>1.61,"overarm path, wrist clear and elbow leads")
      check(peak_hip-hip.z>.052 and current_flex>.40,"weight transfers before the wrist snaps")
      print("height ",h," lob ",lob," hz ",hz," pebble %.3f grip %.3f wrist %.3f grip_delta %.5f wrist_angle %.1f pickup %.4f peak %.2f elbow %.2f face %.3f"%[launch.length(),v.length(),wv.length(),v.distance_to(launch),rad_to_deg(wv.angle_to(launch)),pick_error,max_vel,peak_elbow,closest])
      check(launch.distance_to(tangent)<.02 and (dt>orchard.motion.flight_lead() or launch.distance_to(v)<.02) and max_err<.001 and pick_error<.006 and closest>.16,"matched release and grip")
      check(orchard.launch.distance_to(orchard.preview_start)<.002 and orchard.velocity.distance_to(orchard.preview_velocity)<.005,"preview launch agrees with actual shot")
      check(initial==m.hands[0].mesh and orig==m.hands[1].mesh,"release returns regular hands")
      break
     last=pos0
     el=m.fore[1].global_position
     w=wrist
    var min_x=10.
    var flex=0.
    var largest=0.
    var previous=m.root.to_local(m.fore[1].global_position)
    var transition=0.
    var prev_hand=m.root.to_local(m.hands[1].global_position)
    for i in range(4*hz):
     step(dt)
     var clock=(i+1)*dt
     if clock<orchard.FOLLOW+.08:
      var lead=m.root.to_local(m.feet[0].global_position)
      if clock<.50:drift=maxf(drift,lead.distance_to(contact))
      if clock<.18:rear_lift=maxf(rear_lift,m.root.to_local(m.feet[1].to_global(Vector3(0,-.057,.073))).y)
      if clock>.52:return_lift=maxf(return_lift,lead.y-contact.y)
      var elbow=m.root.to_local(m.fore[1].global_position)
      var hand=m.root.to_local(m.hands[1].global_position)
      if clock<.31:
       min_x=minf(min_x,hand.x)
       flex=minf(flex,m.hands[1].rotation.x)
      if clock>.60:
       transition=maxf(transition,previous.distance_to(elbow))
      largest=maxf(largest,prev_hand.distance_to(hand)/dt)
      previous=elbow
      prev_hand=hand
    print("cross=%.4f flex=%.3f peak=%.3f settle_delta=%.3f"%[min_x,flex,largest,transition])
    check(drift<.002 and rear_lift>.09 and return_lift>.055,"front foot stays planted through delivery, heel rolls and lead foot lifts home")
    check(released and min_x<-.09 and flex<-.48,"release into a relaxed cross-body follow-through")
    check(largest<9. and transition<.045,"no wrist teleports or elbow snap on return to idle")
    if fruit.state!="ground":print("mango state ",fruit.state," miss ",orchard.miss," wind ",orchard.gravity," time ",fruit.age," current state ",orchard.phase)
    check(fruit.state=="ground" and orchard.phase=="idle" and not orchard.following_shot() and not orchard.busy(),"throw settles")
    orchard.reset()
    orchard.interact(g)
    for i in hz+5:step(dt)
    orchard.control(g,KEY_ESCAPE)
    check(initial==m.hands[0].mesh and orig==m.hands[1].mesh and not orchard.holding,"cancel returns regular hands")
 g.hero=prev
 g.free()
 print("THROW MOTION failures = ",failures)
 quit(1 if failures else 0)
