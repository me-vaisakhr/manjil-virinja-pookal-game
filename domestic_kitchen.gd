extends RefCounted
# Coordinates in the shared furniture frame. The kitchen swaps sides on
# alternate plots. The player's clay stove has a separate, lower worktop.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const BRASS=Color("b78336")
const BLACK=Color("302926")
const STACK=Vector3(5.08,2.60,-1.55)
const OUTLET=STACK+U*1.17
const LIMIT=12
var lit
var records={}
var plume
var draught
var stain
var clock=0.

static func fittings(b,player):
 # Hood, tilted cheeks, rolled seam, through-wall flue and rain cap.
 # The vertical length is past the eaves, even on double-storey plots.
 var p=Vector3(3.22,2.22,-1.55)
 var iron=Color("594844")
 for s in [-1.,1.]:
  var edge=p+X*(s*.31)
  var top=p+U*.302+X*(s*.13)
  b.face(edge-Z*.94,edge+Z*.94,top+Z*.17,top-Z*.17,iron)
  b.face(p-X*.31+Z*(s*.94),p+X*.31+Z*(s*.94),p+U*.302+X*.13+Z*(s*.17),p+U*.302-X*.13+Z*(s*.17),iron.lightened(.08))
  b.box(edge,Vector3(.036,.044,1.89),BLACK)
  b.box(p+Z*(s*.94),Vector3(.65,.044,.034),BLACK)
 b.rod(p+U*.285,p+U*.38,.144,BLACK)
 b.rod(p+U*.38,STACK,.119,iron,-1.,10)
 for x in [3.61,4.22,4.94]:
  var q=Vector3(x,2.60,-1.55)
  b.rod(q,q+X*.052,.132,BLACK)
 b.rod(STACK-U*.108,OUTLET,.117,iron,-1.,10)
 b.rod(OUTLET-U*.084,OUTLET,.132,BLACK)
 for s in [-1.,1.]:
  var leg=OUTLET+X*s*.084
  b.rod(leg,leg+U*.132,.014,BLACK)
 b.rod(OUTLET+U*.124,OUTLET+U*.218,.201,Color("843d2e"),.018,10)
 # A brass kettle with a bent bail, spout and turned knob.
 var base=Vector3(3.31 if player else 3.37,1.006 if player else 1.05,-.70 if player else -2.57)
 b.rod(base,base+U*.11,.138,BRASS,.167,12)
 b.rod(base+U*.11,base+U*.217,.167,BRASS,.104,12)
 b.rod(base+U*.217,base+U*.244,.118,BRASS.lightened(.18),.04,12)
 b.rod(base+U*.24,base+U*.278,.026,BLACK)
 b.rod(base+U*.064-X*.091,base+U*.229-X*.262,.049,BRASS,.023)
 b.rod(base+U*.229-X*.262,base+U*.232-X*.264,.016,BLACK)
 for j in 8:
  var q=base+U*.141
  b.rod(q+X.rotated(Z,j*PI/8.)*.163,q+X.rotated(Z,(j+1)*PI/8.)*.163,.012,BLACK)
 # Carved wooden rice paddle hung from the backsplash.
 var peg=Vector3(3.60,1.608,-.422)
 b.rod(peg,peg-U*.374,.019,Color("734327"))
 b.egg(peg-U*.388,Vector3(.015,.087,.064),Color("a76a41"),8,4)

static func _id(h):
 return h.get("key",str(h.index))

static func _now(g):
 return g.day*1440.+g.mins

# Count actual scheduled firings, independent of whether the house is
# streamed in. A scrub records the number already removed at this address.
static func _meals(g,h):
 if h.player:return 0
 var seed=posmod(17*h.serial+g.day*7,113)
 var n=(g.day-1)*3
 if g.mins>=326.+(h.family[0].seed+g.day)%23:n+=1
 if g.mins>=675.+seed%33:n+=1
 if g.mins>=1095.+seed%35:n+=1
 return n

func _record(h):
 var key=_id(h)
 if not records.has(key):records[key]={"uses":0,"clean":0,"kettle":0.,"hot":0.}
 return records[key]

func level(g,h):
 var history=records.get(_id(h))
 var n=_meals(g,h)
 if history:n+=history.uses-history.clean
 return clampi(n,0,LIMIT)

func _heat(g,h):
 var row=_record(h)
 row.hot=_now(g)+1.2
 row.uses+=1
 g.hand_anim=1.
 g.contacts.emit(g,"sizzle",h.frame*Vector3(3.12*h.k,1.11,-1.55),-13.)

func cooked(g):
 _heat(g,g.households.houses[0])

func by_kettle(g):
 # On touch devices walk to the kettle end of the home counter. The
 # clay pot still cooks the player's current recipe with a single tap.
 return g.pos.x>g.new_markers.Kitchen.x+.48

func prompt(g,h,q):
 # Leave the original fish, kanji and sambar shortcuts at home intact.
 # The cook stands at the front burner. Leave the doorway and that
 # approach free for conversation, especially during meal prep.
 if h.player or q.x*h.k<2.25 or q.z>-.91 or q.z< -2.83:return false
 g.prompt="Use kitchen utensils"
 return true

func use(g,h):
 var row=_record(h)
 var amount=level(g,h)
 var label="Brass kettle   ·   Boil well water"
 if row.kettle>0.:label="Water is boiling" if row.kettle>_now(g) else "Pour a cup of boiled water"
 var actions=[[label,_kettle.bind(g,h)],["Rice paddle   ·   Make kanji",_rice.bind(g,h)],["Brush soot off the hood",_scrub.bind(g,h)],["Leave the stove",g.stay]]
 var text="Clean" if amount==0 else ("Light soot" if amount<4 else ("Smoky" if amount<9 else "Blackened"))
 g.menu("Aduppu   ·   "+text+"\nUse your own rice or water drawn from the home well.",actions)

func _kettle(g,h):
 var row=_record(h)
 if row.kettle>_now(g):
  g.message("The kettle is still on the boil.")
  return
 if row.kettle>0.:
  row.kettle=0.
  g.hand_anim=1.
  g.stamina=minf(100.,g.stamina+16.)
  g.contacts.emit(g,"sip",g.pos+U*1.45,-10.)
  g.finished("You drank a cup of boiled water.")
  return
 if not g.flags.get("water",false):
  g.message("Draw water at your well first.")
  return
 g.flags.water=false
 _heat(g,h)
 row.kettle=_now(g)+2.
 g.finished("Let the kettle boil and cool for two village minutes.")

func _rice(g,h):
 if not g.flags.get("rice",false):
  g.message("Bring a measure of rice from the grocer.")
  return
 g.flags.rice=false
 _heat(g,h)
 g.stamina=100.
 g.finished("You stirred the kanji and ate a bowl. Full energy.")

func _scrub(g,h):
 var row=_record(h)
 if row.hot>_now(g) or lit==h:
  g.message("Let the stove cool before brushing the hood.")
  return
 if level(g,h)==0:
  g.message("The hood is already clean.")
  return
 row.clean=_meals(g,h)
 row.uses=0
 g.hand_anim=1.
 g.contacts.emit(g,"wood",g.pos+U*1.68,-15.)
 g.finished("You brushed the soot off the hood.")

func _build_stain(g):
 # The feathered edges sit just outside the metal, on the sloping cheek.
 var b=Craft.new()
 var p=Vector3(2.904,2.22,-1.55)
 for i in 35:
  var t=i/35.
  var size=.02+.098*absf(sin(14.*t)+.25*cos(33.*t))
  var start=p+Z*(1.85*t-.925)
  var v=Vector3(.18,.302,-.77*(2.*t-1.))*size/.302
  var w=Z*.056
  b.face(start,start+w,start+w+v,start+v,Color(.064,.046,.036,.91))
  b.colors[-1].a=0.
  b.colors[-2].a=0.
 # Smoky plaster above both rings and either side of the ventilator.
 # Fade each patch to zero at its perimeter, keeping the vent clear.
 for patch in [[1.37,-1.08,.304,.53],[1.34,-2.06,.27,.39],[2.31,-1.66,.137,.72],[2.59,-1.012,.26,.216],[2.61,-2.54,.27,.197]]:
  var center=Vector3(3.996,patch[0],patch[1])
  var prev=center+U*patch[2]
  for i in range(1,19):
   var angle=TAU*i/18.
   var edge=center+(U*cos(angle)*patch[2]+Z*sin(angle)*patch[3])*(.92+.08*cos(5.*angle))
   b.face(center,prev,edge,center,Color(.06,.04,.034,.87))
   b.colors[-2].a=0.
   b.colors[-3].a=0.
   prev=edge
 b.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 stain=b.flush(g)
 stain.name="Woodsmoke on hood"
 stain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func tick(g,dt,cooking):
 clock+=dt
 lit=cooking
 # Keep the embers when the fire dies down. The player's wood stove and
 # its point light should go out together once the last firing has cooled.
 var home=records.get("1")
 var burning=(home!=null and home.hot>_now(g)) or g.paper.source=="stove"
 g.stove_flame.visible=burning
 g.hearth.visible=burning
 var nearest
 var fire=cooking
 var best=6.*6.
 var fire_dist=g.actor.position.distance_squared_to(cooking.frame.origin) if cooking else INF
 for h in g.households.near:
  var dist=g.actor.position.distance_squared_to(h.frame.origin)
  if dist<best:
   best=dist
   nearest=h
  var row=records.get(_id(h))
  if dist<fire_dist and (burning if h.player else (row and row.hot>_now(g))):
   fire_dist=dist
   fire=h
   if not h.player:lit=h
 if nearest and level(g,nearest)>0:
  if not stain:_build_stain(g)
  stain.show()
  stain.transform=nearest.frame*Transform3D(Basis.IDENTITY.scaled(Vector3(nearest.k,1.,1.)),Vector3.ZERO)
  stain.mesh.surface_get_material(0).albedo_color.a=minf(1.,.15+.08*level(g,nearest))
 elif stain:stain.hide()
 if not fire:
  if plume:plume.hide()
  if draught:draught.hide()
  return
 if not plume:
  plume=g.waiter.kitchen.steam[0].duplicate(0)
  plume.name="Chimney draught"
  g.add_child(plume)
  draught=plume.duplicate(0)
  draught.name="Wood smoke entering hood"
  g.add_child(draught)
 draught.visible=fire.frame.origin.distance_squared_to(g.actor.position)<64.
 if draught.visible:
  draught.transform=fire.frame
  for i in draught.get_child_count():
   var w=draught.get_child(i)
   var t=fposmod(clock*.72+i*.2,1.)
   var x=2.89+.34*smoothstep(.51,1.,t)+.022*sin(9.*t+i)
   w.position=Vector3(fire.k*x,lerpf(1.14 if fire.player else .67,2.27,t),(-1.55 if fire.player else -1.1)+.064*sin(5.*t+i))
   w.scale=Vector3.ONE*(.62+1.85*t)
   w.modulate=Color(.55,.51,.47,.31*sin(PI*t))
 plume.show()
 plume.position=fire.frame*Vector3(OUTLET.x*fire.k,OUTLET.y+.14,OUTLET.z)
 var wind=preload("res://breeze.gd").sample(clock,plume.position,g.weather_amount)
 var storm=g.weather_amount
 for i in plume.get_child_count():
  var puff=plume.get_child(i)
  var t=fposmod(clock*(.39+.19*storm)+i*.2,1.)
  puff.position=Vector3(.07*sin(4.*t+i)*t,lerpf(1.32,.8,storm)*t,.065*cos(6.*t+i)*t)+wind*(2.2*t*t)
  puff.scale=Vector3(1.25+4.8*t,1.4+4.1*t,1.25+4.8*t)
  puff.modulate=Color(.48,.45,.42,(.65-.25*storm)*sin(PI*t)*(1.-.42*t))

func snapshot():
 return records.duplicate(true)

func restore(g,data):
 records.clear()
 lit=null
 if plume:plume.hide()
 if draught:draught.hide()
 if stain:stain.hide()
 if not data is Dictionary:return
 for key in data:
  if key!="1" and not g.households.budget.homes.has(key):continue
  var row=data[key]
  if not row is Dictionary:continue
  var valid=true
  for field in ["uses","clean","kettle","hot"]:
   var v=row.get(field)
   if not (v is int or v is float) or not is_finite(v) or v<0 or v>2147483647.:valid=false
  if valid:records[key]={"uses":int(row.uses),"clean":int(row.clean),"kettle":row.kettle,"hot":row.hot}
