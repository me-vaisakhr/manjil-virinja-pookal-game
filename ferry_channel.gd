extends RefCounted

# Public jetties are separate from the personal canoe moorings at 12, 35
# and 112 m. The berth is measured at the centre of the hull, not the seat.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const REACH=24.4
const CAMP=124.4
const OFFSHORE=3.45
const LIP=.91
const HALF_WIDTH=1.80
const EASE=.16
const PACE=2.6
var duration=0.
var length=0.
var lane=Curve3D.new()
# Shared with terrain and collision: center X, half-length, center Z.
var decks=[]

func setup(g,shuttle):
 if not decks.is_empty():return
 _landing(g,shuttle,true,REACH)
 _landing(g,shuttle,false,CAMP)
 if g.walls.has_meta("district_grid"):g.walls.remove_meta("district_grid")
 var a=shuttle.berths[0]
 var b=shuttle.berths[1]
 # Follow the fairway through the two bends. Straight runs at the ends
 # leave enough room to swing the stern clear of the piles before turning.
 lane.bake_interval=.18
 lane.add_point(a,Vector3.ZERO,X*2.)
 lane.add_point(a+X*3.5,-X*1.15,X*1.84)
 lane.add_point(Vector3(30.35,-.08,31.),-Z*3.9,Z*6.)
 lane.add_point(Vector3(31.2,-.08,55.),-Z*8.,Z*10.)
 lane.add_point(Vector3(21.3,-.08,82.),-Z*10.,Z*14.)
 lane.add_point(Vector3(31.,-.08,116.),Vector3(-1.6,0.,-6.2),Vector3(1.,0.,3.875))
 lane.add_point(b-X*3.5,-X*3.,X*1.15)
 lane.add_point(b,-X*2.)
 length=lane.get_baked_length()
 duration=length/((1.-EASE)*PACE)

# Integrate a short linear acceleration and braking interval. Sampling by
# distance prevents any lurch as the spacing of the river bends changes.
func sample(bank:int,progress:float)->Transform3D:
 var t=clampf(progress,0.,1.)
 var u=minf(t,1.-t)
 var s=(.5*u*u/EASE if u<EASE else u-.5*EASE)*length/(1.-EASE)
 var at=s if (t<.5)==(bank==0) else length-s
 var position=lane.sample_baked(at)
 var forward=lane.sample_baked(minf(length,at+.28))-lane.sample_baked(maxf(0.,at-.28))
 if bank:forward=-forward
 # A short sideways push off the mooring, then the bow takes the lead.
 # At either landing return to yaw zero for the fixed boarding steps.
 var angle=atan2(-forward.x,-forward.z)*smoothstep(.36,3.48,s)
 return Transform3D(Basis(U,angle),position)

func clear_of_jetties(p:Vector3,course:float)->bool:
 for center in decks:
  if absf(p.z-center.z)>5.2 or absf(p.x-center.x)>6.:continue
  var axis=Vector3(sin(course),0.,cos(course))
  for i in range(-5,6):
   var pt=p+axis*(.60*i)
   var margin=.77-.022*i*i
   if absf(pt.z-center.z)<HALF_WIDTH+margin and absf(pt.x-center.x)<center.y+margin:return false
 return true

func _landing(g,shuttle,west,z):
 var side=1. if west else -1.
 var x=g.bank_at(z,west)
 var berth=Vector3(x+OFFSHORE*side,-.08,z)
 var center_z=z
 shuttle.berths.append(berth)
 shuttle.entries.append(berth+Vector3(-2.44*side,.2,.75))
 var queue=[]
 # Leave room for the coconut palm at (18,24) beside the west landing.
 for dz in [-1.40,.54,1.69]:
  var px=x-side*2.5
  var pz=center_z+dz
  queue.append(Vector3(px,g.surface_height(px,pz)+.02,pz))
 shuttle.waits.append(queue)

 var c=Craft.new()
 var timber=g.wood.lightened(.12)
 var coir=Color("b5935d")
 var start=x-side*.64
 var span=OFFSHORE-LIP+.64
 var mid=start+side*span*.5
 decks.append(Vector3(mid,span*.5,center_z))
 # Solid deck, shallow sloping apron and a separate lip at the edge.
 # The collision plane here is also used when the player walks back ashore.
 var count=ceili(span/.24)
 for j in count:
  var q=Vector3(start+side*span*(j+.5)/count,.045,center_z)
  c.box(q,Vector3(span/count-.007,.15,2.*HALF_WIDTH),timber*(.88+.066*(j%4)))
 g.solid(mid,center_z,span,2.*HALF_WIDTH,.15,-.03)
 var top=Vector3(start,.12,center_z)
 var toe=top-X*side*.72-U*.124
 var w=Z*HALF_WIDTH*side
 g.slope_piece(toe-w,top-w,top+w,toe+w)
 c.face(toe+w,top+w,top-w,toe-w,timber)
 for dz in [-1.73,1.73]:
  var first=Vector3(start+side*.32,0.,center_z+dz)
  var last=first+X*side*(span-.50)
  for pier in [first,last]:
   c.rod(pier-U*.97,pier+U*.73,.07,timber*.64)
   for n in 3:c.ring(pier+U*(.53+n*.028),X,Z,.079,.014,coir,9)
  var sag=(first+last)*.5+U*.44
  c.rod(first+U*.56,sag,.022,coir)
  c.rod(sag,last+U*.56,.022,coir)
  g.solid(mid+side*.07,center_z+dz,span-.39,.15,.68)
 # A bilingual destination board faces the approach. Keep the post and
 # board clear of the path from the waiting spots to the boarding point.
 var post=Vector3(start+.32*side,0.,center_z-1.73)
 var board=post+U*1.85-Z*.41
 c.rod(post+U*.69,post+U*2.22,.055,timber*.7)
 c.box(board,Vector3(.09,.64,1.80),g.teal.darkened(.48))
 for k in [-1.,1.]:c.box(board+U*.30*k,Vector3(.098,.024,1.8),g.ivory)
 var front=board-X*side*.057
 var label=g.text3(g,front+U*.093,"കടത്തുവള്ളം",.005,-side*PI*.5)
 label.font=preload("res://fonts/board.tres")
 label.language="ml"
 label.pixel_size=minf(.005,1.62/label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,48).x)
 g.text3(g,front-U*.155,"TO FERRY CAMP" if west else "TO KADAVU",.00315,-side*PI*.5)
 # Name the arrival shore on the river-facing side too.
 var back=board+X*side*.063
 g.text3(g,back+U*.09,"KADAVU" if west else "FERRY CAMP",.0041,side*PI*.5)
 g.text3(g,back-U*.135,"06 AM   -   06 PM",.00245,side*PI*.5)
 c.flush(g).name="Kadavu jetty" if west else "Ferry Camp jetty"
