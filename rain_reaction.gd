extends RefCounted

# Temporary animation layer. Undo it before the gait, rider IK, eye contact
# and jobs read the skeleton again, including on a skipped rendering frame.
const U=Vector3.UP
const X=Vector3.RIGHT
const Pose=preload("res://social_pose.gd")
const STREAKS=52
const BEADS=14
const REACH=17.
var joints=[]
var lids=[]
var seen={}
var age=0.
var spray
var beads
var air_velocity=Vector3.ZERO
var intensity=0.
var exposed=false
var close_view=false

func clear_pose():
 for pair in joints:
  if is_instance_valid(pair[0]) and pair[0].transform==pair[2]:pair[0].transform=pair[1]
 for pair in lids:
  if is_instance_valid(pair[0]) and is_equal_approx(pair[0].get_blend_shape_value(0),pair[2]):
   pair[0].set_blend_shape_value(0,pair[1])
 joints.clear()
 lids.clear()

# The exact oriented boxes from the rain shader also cover open verandas,
# sloped cabins, prayer galleries, and the temporary festival roof.
static func sheltered(cover,point):
 var p=Vector4(point.x,point.y,point.z,1.)
 for i in cover.count:
  var k=i*3
  if absf(cover.planes[k].dot(p))>1.:continue
  if absf(cover.planes[k+1].dot(p))>1.:continue
  if absf(cover.planes[k+2].dot(p))<=1.:return true
 return false

static func _hold(t,a,b,c,d):
 return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func _shield(g,m,t,effort):
 # Lift the left hand across the brow, sweep the eyes, lower it clear
 # of the chin. Bend the elbow outward and preserve the stride below.
 var w=_hold(t,.10,.51,1.45,1.94)*effort
 if w<.001:return
 var sweep=smoothstep(.95,1.47,t)
 var down=_hold(t,.76,1.02,1.28,1.58)
 var head=m.body.global_transform.affine_inverse()*m.head.global_transform
 var wrist=head*Vector3(.013-.144*sweep,.194-.079*down,-.204+.017*down)
 var arm=m.arms[0]
 var fore=m.fore[0]
 var hand=m.hands[0]
 var shoulder=arm.position
 wrist=shoulder+(wrist-shoulder).limit_length(.509)
 var elbow=g.limb_joint(shoulder,wrist,Vector3(-1.,-.46,-.67),.284,.23)
 var upper=Basis(Quaternion(-U,(elbow-shoulder).normalized()))
 var lower=Basis(Quaternion(-U,(wrist-elbow).normalized()))
 # The fingers point across the brow, the palm gradually turns in.
 var palm=head.basis.orthonormalized()*Basis(X,-.27-1.06*down)*Basis(Vector3.BACK,PI*.5)
 for piece in [[arm,upper],[fore,upper.transposed()*lower],[hand,lower.transposed()*palm]]:
  var node=piece[0]
  var rest=node.transform
  node.basis=rest.basis.slerp(piece[1],w)
  joints.append([node,rest,node.transform])

# Prepare the wrist in torso space and bend the elbow to the outside.
# Use the current bone scales. Restore the animation layer before IK.
static func guard(g,m,history,i,wrist,digits,normal,weight):
 if weight<.0001:return
 var sign0=i*2.-1.
 var shoulder=m.arms[i].position
 wrist=shoulder+(wrist-shoulder).limit_length(.51)
 var pole=Vector3(sign0,-.29,-.8)
 var elbow=g.limb_joint(shoulder,wrist,pole,.284,.23)
 var top=Basis(Quaternion(-U,(elbow-shoulder).normalized()))
 var lower=Basis(Quaternion(-U,(wrist-elbow).normalized()))
 var axis=digits.normalized()
 var edge=axis.cross(normal).normalized()
 var palm=Basis(edge.cross(axis)*sign0,-axis,edge*sign0)
 for link in [[m.arms[i],top],[m.fore[i],top.transposed()*lower],[m.hands[i],lower.transposed()*palm]]:
  var node=link[0]
  var rest=node.transform
  node.basis=rest.basis.orthonormalized().slerp(link[1],weight).scaled(rest.basis.get_scale())
  history.append([node,rest,node.transform])

# In a sustained downpour the other arm comes up over the crown as
# the first finishes wiping the eyes. Keep both soles on their steps.
func _canopy(g,m,t,period,strength):
 var weight=_hold(t,1.12,1.85,minf(period-.99,3.96),minf(period-.25,4.66))*strength
 if weight<.0001:return
 Pose._lean(m,{"rest":joints},Vector3(-.16*weight,.063*weight,-.071*weight))
 var head=m.body.global_transform.affine_inverse()*m.head.global_transform
 var wrist=head*Vector3(.136,.352+.009*sin(4.*t),-.034)
 guard(g,m,joints,1,wrist,head.basis*Vector3(-1.,.048,-.19),head.basis*U,weight)

func _react(g,m,free_hand,player=false,speed=0.):
 if not m or not is_instance_valid(m.root) or not m.has("head"):return
 if m.root.has_meta(&"road_injury"):return
 if not player and (not m.root.is_visible_in_tree() or m.root.global_position.distance_squared_to(g.actor.position)>REACH*REACH):return
 var id=m.root.get_instance_id()
 if seen.has(id):return
 seen[id]=true
 if m.get("enclosed",false) or g.umbrellas.covered(m):return
 var eye=m.head.get_node("Portrait").to_global(Vector3(0.,.15,-.136))
 if sheltered(g.rain_cover,eye):return
 var s=absf(float(m.profile.seed%779))/779.
 var start=.07+.48*s
 var period=4.25+3.6*s
 var t=fposmod(age-start,period)
 var side=1. if int(m.profile.seed)%2 else -1.
 var motion=m.root.global_basis.orthonormalized()
 var relative=Vector3(-2.82,-15.,.55)+motion.z*speed
 var rush=clampf(absf(speed)/11.,0.,1.)
 var wet=smoothstep(0.,.32,age-start)*intensity
 var flinch=_hold(t,.01,.14,.31,.88)
 var blink=_hold(t,.043,.109,.147,.279)
 var squint=wet*(.15+.22*rush+.16*flinch)
 var rest=m.head.transform
 var pitch=-wet*(.135+.151*rush+.146*flinch+.024*sin(4.1*t))
 var yaw=wet*(.11*relative.dot(motion.x)/6.+side*.17*flinch)
 var roll=wet*side*(.045+.071*flinch)
 m.head.basis=rest.basis*Basis.from_euler(Vector3(pitch,yaw,roll))
 joints.append([m.head,rest,m.head.transform])
 if m.has("face_anim") and m.face_anim.has("lids"):
  var node=m.face_anim.lids
  var normal=node.get_blend_shape_value(0)
  var closing=maxf(normal,maxf(squint,blink*wet))
  node.set_blend_shape_value(0,closing)
  lids.append([node,normal,closing])
 if free_hand and not g.monsoon.reactions.has(id) and available(m):
  _shield(g,m,t,smoothstep(.25,.75,wet))
  _canopy(g,m,t,period,smoothstep(.67,.98,wet))
 if player:
  air_velocity=relative
  exposed=true
  close_view=(g.mode=="moto" and g.travel_view and g.loan.detail==0) or (g.mode=="foot" and g.use_view and g.view_dist<.65)
  if close_view and g.mode=="moto" and flinch>0.:
   # Echo the involuntary nod very slightly from the saddle. A full
   # head rotation here would take the road and controls out of view.
   var camera=g.cam.transform
   g.cam.rotate_object_local(X,-.019*flinch*wet*rush)
   joints.append([g.cam,camera,g.cam.transform])
  _rain(g,m,relative,rush,close_view)

static func available(m):
 return Pose.available(m) and not (m.get("market_parcel") and m.market_parcel.visible)

static func _free(g):
 return (not g.cafe.locked() and not g.chaya.active and not g.switches.homes.motion
  and not g.sand.busy() and not g.well.busy and not g.groves.busy()
  and not g.village_dog.petting and g.paddy.action.is_empty() and g.fauna.handling.is_empty()
  and g.glance.weight<=0. and not g.events.motion.action and not g.events.rhythm)

static func hands_free(g):
 return not g.tea and g.hand_anim<=0. and g.call_gesture<=0. and not g.oars_and_pedals.pushing and not g.groves.holding

func tick(g,dt):
 # The normal game clears before posing. Also support clock jumps and
 # direct ticks during a camera transition without accumulating an offset.
 if joints:clear_pose()
 seen.clear()
 exposed=false
 close_view=false
 if not g.raining:
  if spray:spray.hide()
  if beads:beads.hide()
  age=0.
  return
 age+=dt
 intensity=clampf(.34+.66*g.weather_amount,0.,1.)
 if g.board.is_empty() and not g.swimming.wet and not g.school.playing:
  var mode=g.mode
  if mode=="moto" and g.riding.active and g.riding.active.state=="ride":
   _react(g,g.hero,false,true,g.riding.active.speed)
  elif mode in ["bike","boat","ferry"]:
   _react(g,g.hero,false,true,g.speed)
  elif mode=="foot" and _free(g):
   _react(g,g.hero,hands_free(g),true,g.speed)
 if spray and not exposed:spray.hide()
 if beads and not close_view:beads.hide()
 for w in g.walker:
  if not w.get("working",false) and not w.m.get("holding_cup",false) and not w.m.get("replying",false):
   _react(g,w.m,true)
 for m in g.cast:
  if m.root!=g.hero.root and m.lap_mix<.35:_react(g,m,false)
 for c in g.traffic_brain.commuters:
  if c.has("m"):_react(g,c.m,false,false,c.vel)
 for a in g.households.visible:
  if a.outdoors and a.m and not a.has("commuting"):
   _react(g,a.m,a.walking and a.greet<=0. and not a.has("errand") and not a.has("sand_role"))
 if g.school.nearby:
  for m in g.school.people.people:_react(g,m,false)
 if g.market_beat.working:
  _react(g,g.market_beat.people.officer,false)
  _react(g,g.market_beat.people.porter,false)
  _react(g,g.market_beat.haul.art.driver,false,false,g.market_beat.haul.speed)
 # These rigs live outside the main cast. Preserve the oar, reins and
 # envelope grips, and leave the swimming and face-washing poses alone.
 _react(g,g.shuttle.oarsman,false)
 for r in g.shuttle.riders:_react(g,r.m,false)
 for r in g.river_visits.visitors:
  if r.phase in ["return","wade"] and r.distance<.4:_react(g,r.m,false)
 if g.post.rounds.out:_react(g,g.post.rounds.m,g.post.rounds.walking)

func _pool(g,mesh,count,name0):
 var node=MultiMeshInstance3D.new()
 node.name=name0
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=true
 batch.mesh=mesh
 batch.instance_count=count
 node.multimesh=batch
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.add_child(node)
 return node

func _material():
 var material=StandardMaterial3D.new()
 material.vertex_color_use_as_albedo=true
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 return material

func _lens(g):
 # A small shared sprite with a clear centre, a dark rim and two highlights.
 # Use world-space quads in front of the player camera, never a screen copy.
 var img=Image.create(48,48,false,Image.FORMAT_RGBA8)
 for y in 48:
  for x in 48:
   var uv=Vector2(x-23.5,y-23.5)/23.
   var d=uv.length()
   var bright=exp(-21.*uv.distance_squared_to(Vector2(-.35,-.52)))+.48*exp(-10.*uv.distance_squared_to(Vector2(.12,.62)))
   var value=clampf(.22+bright*1.31,0.,1.)
   var opacity=(1.-smoothstep(.75,1.,d))*(.037+.19*smoothstep(.49,.74,d)+.72*bright)
   img.set_pixel(x,y,Color(value,value+.08,value+.14,opacity))
 img.generate_mipmaps()
 var quad=QuadMesh.new()
 var material=_material()
 material.albedo_texture=ImageTexture.create_from_image(img)
 quad.material=material
 beads=_pool(g,quad,BEADS,"Rain on the rider's face")

func _rain(g,m,velocity,rush,pov):
 if not spray:
  var drop=BoxMesh.new()
  drop.size=Vector3.ONE
  drop.material=_material()
  spray=_pool(g,drop,STREAKS,"Wind driven rain")
 var anchor=g.cam.global_position if pov else m.root.global_position+Vector3.UP*.89
 var dir=velocity.normalized()
 var cross=dir.cross(Vector3.FORWARD).normalized()
 var side=cross.cross(dir)
 var length=velocity.length()
 var count=roundi(STREAKS*intensity*(.58+.42*rush))
 if not pov:count=roundi(count*.31)
 spray.position=anchor
 spray.show()
 spray.multimesh.visible_instance_count=count
 for i in count:
  var t=fposmod(age*.5*length+i*.618034,1.)
  var hit=Vector3(sin(23.2*i),cos(17.7*i),cos(9.7*i))
  var point=hit*.48-dir*2.*(1.-t) if pov else hit*1.84-dir*3.6*(.5-t)
  var size=.0019 if not pov else .0026
  var extent=length*(.004+.002*sin(6.5*i))
  var shape=Basis(cross*size,dir*extent,side*size)
  var opacity=(1.-smoothstep(.92,1.,t))*smoothstep(0.,.19,t)
  if not pov:opacity*=.42*smoothstep(.42,1.06,Vector2(point.x,point.z).length())
  if pov:opacity*=smoothstep(.22,.57,point.length())
  spray.multimesh.set_instance_transform(i,Transform3D(shape,point))
  spray.multimesh.set_instance_color(i,Color(.79,.91,1.,.53*opacity))
 if not pov:return
 if not beads:_lens(g)
 beads.show()
 beads.global_transform=g.cam.global_transform
 var depth=maxf(.18,g.cam.near*2.)
 var half=depth*tan(deg_to_rad(g.cam.fov)*.5)
 var aspect=g.get_viewport().get_visible_rect().size.aspect()
 var wind=g.cam.global_basis.transposed()*dir
 var n=roundi(BEADS*intensity*(.31+.69*rush)*clampf(.64+wind.z,.36,1.))
 beads.multimesh.visible_instance_count=n
 for i in n:
  var t=fposmod(age*(.65+.35*rush)+i*.618034,1.)
  var x=.85*sin(47.7*i+2.)+wind.x*t*.1
  var y=.74*cos(i*2.61+.7)-.38*t*t
  var radius=half*(.02+.017*sin(7.21*i)+.008*rush)
  var drop=Vector3(x*half*aspect,y*half,-depth)
  var shape=Basis.from_scale(Vector3(radius,radius*(1.16+.46*t),1.))
  var alpha=_hold(t,0.,.052,.58,1.)*(.37+.48*rush)*smoothstep(.11,.4,Vector2(x,y).length())
  beads.multimesh.set_instance_transform(i,Transform3D(shape,drop))
  beads.multimesh.set_instance_color(i,Color(1.,1.,1.,alpha))
