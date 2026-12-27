extends RefCounted
# The wearer can glance down without pausing the village clock.
const Clock=preload("res://village_clock.gd")
var remaining=0.
var weight=0.

static func worn(g):
 return g.hero.profile.wrist in [1,4,5] and is_instance_valid(g.hero.get("watch_hour"))

static func at_bars(g):
 return g.board.is_empty() and (g.mode in ["jeep","drive"] or (g.mode=="moto" and g.riding.active and g.riding.active.state=="ride"))

static func available(g):
 if at_bars(g):return g.dialogue==""
 return g.mode=="foot" and g.board.is_empty() and g.dialogue=="" and not g.swimming.wet and not g.well.busy and not g.village_dog.petting and g.fauna.handling.is_empty() and g.paddy.action.is_empty() and not g.groves.busy() and not g.cafe.locked() and not g.chaya.active and not g.tea and not g.umbrellas.requested and g.call_gesture<=0. and g.hand_anim<=0.

func toggle(g):
 if not worn(g):
  g.message("No watch on this wrist. Try the watch stall or K for clothes.",3.)
 elif not available(g):
  g.message("Free your hands to check your watch.",1.6)
 else:
  remaining=0. if remaining>0. else 4.

func tick(g,dt):
 if remaining<=0. and weight<=0.:return
 if not available(g) or not worn(g):
  weight=0.
  remaining=0.
  return
 remaining=maxf(0.,remaining-dt)
 weight=move_toward(weight,1. if remaining>0. else 0.,dt*2.75)
 if weight<=0. or at_bars(g):return
 var w=smoothstep(0.,1.,weight)
 var m=g.hero
 var s=m.root.global_basis.get_scale().x
 var base=m.root.global_basis.orthonormalized()
 var shoulder=m.arms[1].global_position
 var wrist=m.root.to_global(Vector3(-.004,1.237,-.331))
 var elbow=g.limb_joint(shoulder,wrist,base*Vector3(.68,-1.,-.3),.284*s,.23*s)
 # Turn the dial normal toward the eyes, keeping the strap across the wrist.
 var y=(elbow-wrist).normalized()
 var gaze=(m.head.get_node("Portrait").to_global(Vector3(0,.134,-.09))-wrist).normalized()
 var z=gaze.cross(y).normalized()
 var bend=Basis(y.cross(z),y,z)
 var idle=m.fore[1].global_basis.orthonormalized()
 g.aim_down(m.arms[1],elbow-shoulder,s,w)
 m.fore[1].global_basis=idle.slerp(bend,w).scaled(Vector3.ONE*s)
 m.hands[1].basis=m.hands[1].basis.orthonormalized().slerp(Basis(Vector3.RIGHT,.10),w)
 m.head.rotation.x=lerpf(m.head.rotation.x,-.56,w)
 m.head.rotation.y=lerpf(m.head.rotation.y,-.09,w)

static func face(h,center:Vector2,r:float,mins:float):
 var m=Clock.display_minute(mins)
 var palette=preload("res://keepsake.gd").finish(h.g.hero.profile.wrist)
 var ink=palette[3]
 var metal=palette[1]
 h.draw_rect(Rect2(center+Vector2(.92,-.064)*r,Vector2(.17,.128)*r),metal)
 for ring in [[1.,ink],[.972,metal],[.914,palette[4]],[.883,metal.darkened(.34)],[.853,palette[2]]]:
  h.draw_circle(center,ring[0]*r,ring[1],true,-1.,true)
 for i in 60:
  var axis=Vector2.UP.rotated(TAU*i/60.)
  var heavy=i%5==0
  h.draw_line(center+axis*r*(.675 if heavy else .761),center+axis*r*.809,Color("a53a26") if i==0 else ink,maxf(.75,r*(.045 if heavy else .011)),true)
 if r>=56.:
  for n in [3,6,9,12]:
   var p=center+Vector2.UP.rotated(TAU*n/12.)*r*.51
   h.line_text(p.x,p.y+r*.073,str(n),roundi(r*.19),ink,h.title,true)
 for v in [[m%720/720.,.46,.061],[m%60/60.,.68,.037]]:
  var a=Vector2.UP.rotated(v[0]*TAU)*r
  h.draw_line(center-.105*a,center+v[1]*a,ink,v[2]*r,true)
 h.draw_circle(center,r*.056,metal,true,-1.,true)

func draw(h):
 if weight<=.27 or h.g.dialogue!="" or not worn(h.g):return
 var p=Vector2(h.size.x*.5,h.size.y-.5*184.-50.+22.*(1.-weight))
 h.box(Rect2(p-Vector2(179,92),Vector2(358,184)),h.ink,21)
 var c=p+Vector2(-85,0)
 h.box(Rect2(c-Vector2(32,92),Vector2(64,184)),preload("res://keepsake.gd").finish(h.g.hero.profile.wrist)[0],8)
 for side in [-27,27]:
  for t in range(-90,90,7):h.draw_line(c+Vector2(side,t),c+Vector2(side,t+3),Color("ca9c6b"),1.,true)
 face(h,c,76.,h.g.mins)
 h.line_text(p.x+76,p.y-36,"KADAVU   /   DAY %02d"%h.g.day,14,h.gold,h.body,true)
 h.line_text(p.x+76,p.y+10,h.g.msg_time(),29,h.white,h.title,true)
 h.line_text(p.x+76,p.y+48,"7    Close" if at_bars(h.g) else "7    Lower wrist",15,h.mint,h.body,true)
