extends RefCounted

# Each building owns its figures. The altar, sanctum and mihrab are in
# local -Z, so the site transform also sets the prayer direction.
const Identity=preload("res://identity.gd")
const Craft=preload("res://craft.gd")
const Portrait=preload("res://portrait.gd")
const Tailor=preload("res://tailor.gd")
const Hair=preload("res://hair14.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const COTTON=Color("fcf3dc")
const KASAVU=Color("dfa842")
enum Prayer { ROSARY, ANJALI, QIYAM }

var host
var people=[]

func setup(g,church:Node3D,temple:Node3D,mosque:Node3D):
 host=g
 var state=g.rng.state
 var batch=g.b
 g.b=Craft.new()
 # Quiet personal prayer in the nave, clear of the centre aisle.
 _place(church,Vector3(-2.48,.046,1.41),Prayer.ROSARY,5,"712b44","b94e52")
 _place(church,Vector3(2.27,.046,2.56),Prayer.ROSARY,16,"54768a")
 # Darshan from either side of the lamp, outside the inner enclosure.
 _place(temple,Vector3(-.93,0,7.36),Prayer.ANJALI,2,"942f44")
 _place(temple,Vector3(.92,0,7.51),Prayer.ANJALI,15,"fff6da")
 _place(temple,Vector3(-1.83,0,8.03),Prayer.ANJALI,8,"23594e","e2ae68")
 # One imam ahead of a straight row. Stay in the standing recitation,
 # so arbitrary cuts and loops never splice together parts of a rak'ah.
 _place(mosque,Vector3(0,.334,1.45),Prayer.QIYAM,11,"fff7e8")
 _place(mosque,Vector3(-.72,.334,3.1),Prayer.QIYAM,7,"6a9692")
 _place(mosque,Vector3(0,.334,3.1),Prayer.QIYAM,4,"d9e5e6")
 _place(mosque,Vector3(.72,.334,3.1),Prayer.QIYAM,3,"b8a28a")
 g.b=batch
 g.rng.state=state
 tick(0.)

func _place(site:Node3D,at:Vector3,prayer:Prayer,index:int,shirt:String,cloth="fcf3dc"):
 var p=Identity.preset(index)
 p.footwear=2
 p.top=4 if p.female else 5
 p.bottom=3 if p.female else 1
 p.pattern=0
 p.shirt=Color(shirt)
 p.cloth=Color(cloth)
 p.trim=KASAVU
 p.border=2 if p.female else 1
 p.wrist=2 if p.female else 0
 p.tuck=false
 p.towel=false
 p.chain=p.female
 p.bindi=p.female and prayer==Prayer.ANJALI
 p.flower=p.bindi
 p.expression=0
 if prayer==Prayer.QIYAM:
  p.hair=3
  p.beard=6 if index==11 else 5
  p.top=3
  p.border=1
  p.trim=p.shirt.darkened(.14)
 elif prayer==Prayer.ANJALI and not p.female:
  p.top=8
  p.towel=true
  p.towel_color=COTTON
 elif prayer==Prayer.ROSARY and p.female:
  p.hair=5
 Identity.derive(p)
 var m=host.person(Vector3.ZERO,p.shirt,p.cloth,0,p.female,0.,p)
 # These are site actors, outside the roaming NPC and dialogue lists.
 host.cast.pop_back()
 m.root.reparent(site,false)
 m.root.name="Worshipper%d"%index
 m.root.position=at
 m.prayer=prayer
 m.phase=index*2.4
 if prayer==Prayer.ANJALI:
  m.root.rotation.y=atan2(at.x,at.z+3.32)
 elif prayer==Prayer.ROSARY:
  m.root.rotation.y=atan2(at.x,at.z+6.)
  m.beads=_rosary(m.body)
  if p.female:_veil(m.head)
 else:
  _cap(m.head)
 people.append(m)

# Resolve both bones in the torso frame, then orient each palm separately.
# This keeps the wrists together across the different shoulder widths.
func _reach(m,i:int,wrist:Vector3,palm:Basis):
 var shoulder:Vector3=m.arms[i].position
 var pole=Vector3((2*i-1)*.38,-1.,-.32)
 var joint:Vector3=host.limb_joint(shoulder,wrist,pole,.284,.23)
 var upper=Basis(Quaternion(-Y,(joint-shoulder).normalized()))
 var lower=Basis(Quaternion(-Y,(wrist-joint).normalized()))
 m.arms[i].basis=upper
 m.fore[i].basis=upper.transposed()*lower
 m.hands[i].basis=lower.transposed()*palm

func _pose(m,t:float):
 var breath=sin(t*.72*m.cadence+m.stitch_phase)
 var pause=smoothstep(.14,.91,sin(t*.39+m.phase))
 var lift=0.
 var lean=.015
 var pitch=.33
 var blink=smoothstep(.992,.999,sin(t*1.34+m.phase))
 if m.prayer==Prayer.ANJALI:
  lift=pause
  lean=.025+.11*lift
  pitch=.085+.205*lift
  blink=maxf(blink,smoothstep(.52,.83,lift))
 elif m.prayer==Prayer.ROSARY:
  lean=.035
  pitch=.16+.132*pause
  blink=maxf(blink,smoothstep(.28,.62,pause))
 # Turn about the hip line. Counter-rotate the pelvis and legs, so the
 # sole and hem remain level throughout the bow and the quiet breaths.
 var torso=Basis(X,-lean+.005*breath)
 m.body.basis=torso
 m.body.position=Y*.771-torso*(Y*.79)
 m.hips.basis=torso.transposed()
 m.head.rotation.x=-pitch+.013*breath
 for i in 2:
  m.legs[i].basis=torso.transposed()
  var side=2.*i-1.
  if m.prayer==Prayer.QIYAM:
   # The right palm rests on the left wrist below the chest.
   var front=[.195,.175,.207,.231,.194][m.profile.build]
   var wrist=Vector3(-.065 if i==0 else .01,1.086+.01*i+.002*breath,-front-.063*i)
   _reach(m,i,wrist,Basis(-side*Z,side*X,-Y))
  else:
   var height=(1.138 if m.prayer==Prayer.ROSARY else 1.20)+lift*.187+.004*breath
   var depth=-.282-.036*lift
   var palm=Basis(X,PI-(.78 if m.prayer==Prayer.ROSARY else .28-.26*lift))
   _reach(m,i,Vector3(side*.028,height,depth),palm)
   if i==0 and m.has("beads"):
    m.beads.transform=Transform3D(torso.transposed(),Vector3(0,height+.039,depth-.052))
 Tailor.animate(m,t*.72,0.)
 Hair.animate(m,t,0.)
 Portrait.animate(m,blink,Vector2(0,-.63),.035,0.,0.)

func tick(t:float):
 var camera=host.get_viewport().get_camera_3d() if host.is_inside_tree() else null
 for m in people:
  var near=camera==null or camera.global_position.distance_squared_to(m.root.global_position)<44.*44.
  if m.root.visible!=near:m.root.visible=near
  if near:_pose(m,t)

# Off-white prayer cap with a narrow woven band on the short-cropped head.
func _cap(head:Node3D):
 var b=Craft.new()
 var stitch=Color("d8c7a0")
 var profile=[[.217,.128],[.223,.133],[.229,.133],[.243,.133],[.247,.133],[.289,.122],[.323,.09],[.342,.048],[.346,0.]]
 for j in range(1,profile.size()):
  var dye=stitch if j in [2,4] else COTTON
  var bottom=profile[j-1]
  var top=profile[j]
  for i in 32:
   var a=i*TAU/32.
   var u=Vector3(sin(a),0,-cos(a)*1.19)
   var v=Vector3(sin(a+TAU/32.),0,-cos(a+TAU/32.)*1.19)
   b.face(Y*bottom[0]+u*bottom[1],Y*top[0]+u*top[1],Y*top[0]+v*top[1],Y*bottom[0]+v*bottom[1],dye)
 b.flush(head,-Z*.0095).name="PrayerCap"

# An ivory head covering falls behind the bun, edged in fine gold.
func _veil(head:Node3D):
 var b=Craft.new()
 var last=[]
 for row in [[.356,.001,.001,0.],[.342,.076,.096,0.],[.305,.117,.136,.43],[.247,.143,.166,.75],[.19,.155,.176,.95],[.119,.163,.222,1.09],[.03,.173,.238,1.1],[-.07,.201,.245,1.17],[-.157,.241,.25,1.24]]:
  var ring=[]
  for i in 41:
   var a=lerpf(row[3],TAU-row[3],i/40.)
   var drape=1.+.034*sin(a*13.)*smoothstep(.0,.21,.19-row[0])
   var p=Vector3(sin(a)*row[1]*drape,row[0],-cos(a)*row[2]*drape)
   ring.append(p)
   if not last.is_empty() and i>0:
    b.face(p,ring[i-1],last[i-1],last[i],COTTON)
   if not last.is_empty() and i in [0,40] and row[3]>0.:
    b.rod(last[i],p,.003,KASAVU,-1.,5)
  last=ring
 b.flush(head).name="HeadCovering"

func _rosary(body:Node3D):
 var b=Craft.new()
 var wood=Color("64321e")
 # Split the loop at its midpoint between the hands. Each half has
 # two decades and half of the middle one, separated by larger beads.
 for side in [-1,1]:
  var prev=Vector3.ZERO
  for i in range(1,29):
   var u=(i-.5)/27.5
   var point=Vector3(side*.023*pow(maxf(0.,sin(PI*u)),.63),-.239*u,0)
   b.rod(prev,point,.0013,KASAVU,-1.,4)
   if i<28:
    var large=i in [6,17]
    b.egg(point,Vector3.ONE*(.005 if large else .0034),KASAVU if large else wood,6,4)
   prev=point
 b.egg(-Y*.239,Vector3(.008,.01,.004),KASAVU,8,5)
 b.rod(-Y*.239,-Y*.31,.0015,KASAVU,-1.,5)
 for i in 5:
  var large=i in [0,4]
  b.egg(-Y*(.256+i*.011),Vector3.ONE*(.005 if large else .0034),KASAVU if large else wood,6,4)
 b.box(-Y*.336,Vector3(.007,.054,.005),KASAVU)
 b.box(-Y*.325,Vector3(.032,.007,.006),KASAVU)
 return b.flush(body)
