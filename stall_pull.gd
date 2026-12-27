extends "res://chaya.gd"
# Balan aerates the tea in his steel tumbler between customers. The work
# surface is fixed to the stall, so it stays put as he serves either seat.
const Pose=preload("res://social_pose.gd")
const DURATION=5.64

func prepare(m):
 board=Node3D.new()
 board.name="BalanTea"
 m.root.get_parent().add_child(board)
 board.global_transform=m.root.global_transform
 var height=.761/board.global_basis.get_scale().x
 rest=[Vector3(-.177,height,-.325),Vector3(.168,height,-.325)]
 for i in 2:cups.append(vessel(i,m.profile.skin))
 stream=MeshInstance3D.new()
 board.add_child(stream)
 park(m)

func park(m):
 busy=false
 stream.hide()
 ml=[ML,0.]
 airborne=0.
 for i in 2:
  cups[i].node.transform=Transform3D(Basis.IDENTITY,rest[i])
  cups[i].grip.hide()
  m.hands[i].show()
  fill(i,0.,.003)

func perform(g,m,now):
 busy=true
 # The return pour refills the steel tumbler, ready for the next pull.
 var source=0 if now<2.78 else 1
 var dest=1-source
 var t=now-START[source]
 var out=fraction(t)
 var arrived=fraction(t-FLIGHT)
 ml[source]=ML*(1.-out)
 ml[dest]=ML*arrived
 airborne=ML*(out-arrived)
 var side=1-2*source
 var hold=smoothstep(.03,.40,now)-smoothstep(5.17,5.59,now)
 var lift=smoothstep(.41,.81,now)-smoothstep(4.74,5.14,now)
 var high=smoothstep(-.35,-.002,t)-smoothstep(FLOW,FLOW+.38,t)
 var catch=smoothstep(-.19,0.,t)-smoothstep(FLOW+FLIGHT,FLOW+FLIGHT+.18,t)
 var low=Vector3(side*.108,.924,-.352)
 var lip=pour_lip(source,t,low.y)
 var angle=tilt_for(source,ml[source])*high
 var size0=m.root.global_basis.get_scale().x
 Pose._lean(m,m.nuance,Vector3(-hold*(.34-.18*lift),0.,0.))
 Pose._tip(m.nuance,m.head,Vector3(-.34+.09*high,-side*.16*high,.026*sin(now*2.9))*hold)
 stream.hide()
 for i in 2:
  var c=cups[i]
  var target=Vector3((2*i-1)*.153,low.y+.053,-.352)
  var tilt=angle if i==source else 0.
  var spin=Basis(Z,-side*tilt)
  if i==source:target=target.lerp(lip-spin*Vector3(side*RAD[i],H[i],0),high)
  else:target=target.lerp(low,catch)
  c.node.transform=Transform3D(spin,rest[i].lerp(target,lift))
  fill(i,tilt,.005*smoothstep(0.,.47,arrived) if i==dest else .003*(1.-high))
  var wrist=c.node.to_global(c.wrist)
  var arm=m.arms[i]
  var pole=board.global_basis*Vector3((2*i-1)*1.19,-1.,.63)
  var elbow=g.limb_joint(arm.global_position,wrist,pole,.284*size0,.23*size0)
  g.aim_down(arm,elbow-arm.global_position,size0,hold)
  g.aim_down(m.fore[i],wrist-elbow,size0,hold)
  c.grip.visible=hold>.998
  m.hands[i].visible=not c.grip.visible
  if c.grip.visible:error=maxf(error,wrist.distance_to(m.hands[i].global_position))
 if t>0. and t<FLOW+FLIGHT:jet(source,t,low)
