extends RefCounted
# Pulkoodu. Local origin at ground level under the ridge. +Z faces the yard.
const Craft=preload("res://craft.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const CREAM=Color("fff2ce")
const TEAK=Color("975023")
const BAMBOO=Color("c58a3f")
const GOLD=Color("f3b438")
const LIGHT=Color("ffdb79")
const HAIR=Color("45251e")
const STRAW=[Color("db993f"),Color("f3c562"),Color("d38a30"),Color("ffc96d"),Color("b56d29")]
const MOSS=[Color("5b982d"),Color("3d7a26"),Color("9abb36"),Color("3f7e38")]

static func build(parent:Node3D) -> void:
 var wood=Craft.new()
 var clay=Craft.new()
 var glow=Craft.new()
 var rng=RandomNumberGenerator.new()
 rng.seed=1225
 _hut(wood,glow,rng)
 _garden(wood,glow,rng)
 clay.anatomical=true
 _parent(clay,glow,Vector3(-.60,.17,.055),true)
 _parent(clay,glow,Vector3(.60,.17,-.055),false)
 _manger(wood,clay,glow,rng)
 _animals(clay)
 for entry in [[wood,"PalmThatch"],[clay,"PaintedClay"],[glow,"StarLanterns"]]:
  var obj=entry[0].flush(parent)
  obj.name=entry[1]
  obj.visibility_range_end=48.
  obj.visibility_range_end_margin=4.
  if entry[0]==glow:
   obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   glow.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   glow.material.emission_enabled=true
   glow.material.emission=Color.WHITE
   glow.material.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
   glow.material.emission_energy_multiplier=.72
 var light=OmniLight3D.new()
 light.name="CribLantern"
 light.position=Vector3(0,1.86,1.19)
 light.light_color=Color("ffdda4")
 light.light_energy=3.8
 light.omni_range=3.8
 light.distance_fade_enabled=true
 light.distance_fade_begin=17.
 light.distance_fade_length=8.
 parent.add_child(light)

static func _ray(a):
 return X*cos(a)+Y*sin(a)

# Thin gilded outlines. Keep the space behind the figures visible.
static func _halo(g,p,r,basis):
 for i in 36:
  var a=basis*_ray(TAU*i/36.)
  var b=basis*_ray(TAU*(i+1)/36.)
  g.face(p+a*r,p+a*(r+.011),p+b*(r+.011),p+b*r,LIGHT)

static func _hut(b,g,rng):
 b.box(Y*.044,Vector3(3.94,.152,2.44),Color("713b22"))
 b.box(Y*.122,Vector3(3.89,.06,2.39),Color("487429"))
 # Open sides frame the miniature painted night sky.
 b.box(Vector3(0,1.09,-1.109),Vector3(3.35,1.94,.062),Color("1a416d"))
 b.face(Vector3(-1.68,2.05,-1.113),Vector3(1.68,2.05,-1.113),Vector3(0,2.98,-1.113),Vector3(0,2.98,-1.113),Color("103463"))
 for i in 59:
  var x=rng.randf_range(-1.64,1.64)
  var pos=Vector3(x,rng.randf_range(.86,2.87-abs(x)*.56),-1.061)
  var h=rng.randf_range(.008,.026)
  g.face(pos-Y*h*1.62,pos+X*h,pos+Y*h*1.62,pos-X*h,CREAM)
 for i in 14:
  var h=rng.randf_range(.33,.81)
  var p=Vector3(-1.56+.24*i,h*.5+.15,-.982)
  b.box(p,Vector3(.239,h,.14),Color("947867"))
  b.box(p+Y*h*.5,Vector3(.249,.042,.162),Color("c5a57b"))
  g.box(p+Y*h*.28+Z*.073,Vector3(.053,.092,.01),LIGHT)
 for s in [-1.,1.]:
  for z in [-1.024,.869]:
   var post=Vector3(1.65*s,.149,z)
   b.rod(post,post+Y*1.935,.072,TEAK,.064)
   b.rod(post+Y*1.406,post-X*s*.489+Y*2.145,.044,BAMBOO)
   b.rod(post+Y*1.843,Vector3(0,2.967,z),.083,TEAK)
   for i in 4:
    var q=post+Y*(1.739+i*.028)
    b.rod(q,q+Y*.024,.079,STRAW[1])
  for i in 4:
   var q=Vector3(s*1.67,.25+i*.177,-1.02)
   b.rod(q,q+Z*1.895,.041,BAMBOO,-1,6)
  # Overlapping palm-leaf courses, each with its own irregular fringe.
  var top=Y*3.026
  var slope=Vector3(s*1.909,-1.113,0)
  b.face(top-Z*1.16,top+Z*.994,top+Z*.994+slope,top-Z*1.16+slope,TEAK)
  for row in 5:
   var start=top+slope*row*.199+Y*(.094-row*.014)
   for i in 45:
    var a=start+Z*(-1.196+.049*i)
    var c=a+slope*rng.randf_range(.194,.244)-Y*.047+Z*rng.randf_range(-.011,.011)
    var w=Z*rng.randf_range(.028,.039)
    var hue=STRAW[rng.randi()%5]
    b.face(a-w,a+Y*.018,c+Y*.013,c-w,hue)
    b.face(a+Y*.018,a+w,c+w,c+Y*.013,hue.darkened(.19))
  for i in 25:
   var p=top+slope*i*.04+Z*1.056
   var v=Y*rng.randf_range(.149,.221)
   b.face(p-X*.049,p+X*.049,p+X*.023-v,p-X*.045-v,STRAW[rng.randi()%5])
   for k in 3:
    var q=p+X*(.032*k-.039)+Z*.013
    var tail=q-v*(.98+sin(i*17+k*4)*.23)+X*s*.043
    b.face(q,q+X*.014,tail+X*.007,tail,STRAW[(i+k)%5])
  # Light strings follow the pitched eaves and the front uprights.
  for i in 15:
   var p=top+slope*i*.066+Z*1.087-Y*.136
   g.egg(p,Vector3(.027,.032,.027),LIGHT if i%4 else Color("ff7c31"),6,3)
  for i in 9:
   var a=Vector3(s*1.65,.32+.176*i,.869)
   g.egg(a+Z*.078+X*sin(i*2.)*.038,Vector3.ONE*.026,LIGHT,6,3)
 b.rod(Y*3.108-Z*1.167,Y*3.108+Z*1.07,.07,BAMBOO,-1,9)
 # Deep folded star with a long descending ray.
 var p=Vector3(0,2.52,1.09)
 b.rod(p,Y*3.06+Z*1.072,.009,HAIR,-1,5)
 for i in 8:
  var r=[.341,.225,.406,.225,.341,.225,.501,.225][i]
  var a=i*TAU/8.
  var edge=p+_ray(a)*r
  for signum in [-1.,1.]:
   var tip=p+Z*.125
   var corner=p+_ray(a+signum*PI/8.)*.111
   g.face(tip,edge,corner,tip,Color("fff8c1") if signum<0 else Color("ffb531"))
   b.face(p-Z*.053,corner,edge,p-Z*.053,GOLD)
   var dot=tip.lerp(edge,.37)+_ray(a+PI*.5)*signum*.024+Z*.005
   b.face(dot-X*.009,dot-Y*.012,dot+X*.009,dot+Y*.012,TEAK)

static func _garden(b,g,rng):
 for i in 59:
  var angle=TAU*i/59.
  var pos=Vector3(1.817*cos(angle),.145,1.052*sin(angle))
  var h=rng.randf_range(.078,.195)
  b.egg(pos,Vector3(.145,h,.133),MOSS[i%4],7,4)
  if i%2==1:
   for k in 6:
    var blade=Vector3(cos(TAU*k/6.),0,sin(TAU*k/6.))
    var tip=pos+blade*.134+Y*h*1.45
    var w=Y.cross(blade)*.036
    b.face(pos,(tip+pos)*.5+w,tip,(tip+pos)*.5-w,MOSS[k%4])
   var q=pos+Y*(h+.033)
   for k in 5:
    var d=Vector3(cos(TAU*k/5.),0,sin(TAU*k/5.))
    var w=Y.cross(d)*.044
    b.face(q,q+d*.051+w,q+d*.093+Y*.022,q+d*.051-w,Color("f2333f") if i%4==1 else Color("ffab18"))
   g.egg(q+Y*.013,Vector3.ONE*.023,LIGHT,5,3)

# Sculpted cape, inset tunic and gold hem around the kneeling figures.
static func _parent(b,g,p,mary):
 var s=1. if mary else -1.
 var basis=Basis(Y,.378*s)
 var h=1.054 if mary else 1.277
 var cloth=Color("1f86e9") if mary else Color("237a52")
 var liner=Color("fff2dd") if mary else Color("eba334")
 var skin=Color("ec9b63") if mary else Color("d27c41")
 var joint=p+Y*(h-.282)
 b.rod(p,joint,.373,cloth,.218,16)
 b.rod(p+Y*.048,p+Y*.079,.372,GOLD,.369,16)
 b.egg(joint,Vector3(.244,.149,.238),cloth,12,6)
 b.rod(joint,joint+Y*.237,.093,skin)
 for signum in [-1.,1.]:
  var rim=joint+basis*Vector3(signum*.104,.027,.229)
  var edge=p+basis*Vector3(signum*.207,.034,.348)
  b.face(joint+basis.z*.254,rim,edge,p+Y*.034+basis.z*.418,liner)
  b.rod(rim,edge,.014,GOLD,-1.,6)
  var shoulder=joint+basis*Vector3(.186*signum,.0,.038)
  var elbow=joint+basis*Vector3(.247*signum,-.261,.186)
  var wrist=joint+basis*Vector3(.046*signum,-.163,.377)
  if !mary and signum>0:
   wrist=joint+basis*Vector3(.332,-.172,.315)
   var base=wrist-Y*(wrist.y-p.y)
   var curve=base+Y*1.548
   b.rod(base,curve,.024,TEAK)
   for n in 11:
    var origin=curve+basis.x*.088
    var a=PI-n*PI*.111
    b.rod(origin+basis*_ray(a)*.088,origin+basis*_ray(a-.111*PI)*.088,.023,BAMBOO,-1.,6)
  b.rod(shoulder,elbow,.105,cloth,.116)
  b.egg(elbow,Vector3.ONE*.112,cloth)
  b.rod(elbow,elbow.lerp(wrist,.905),.114,cloth,.081)
  b.rod(elbow.lerp(wrist,.804),wrist,.096,GOLD,.086)
  b.egg(wrist+Y*.037,Vector3(.057,.084,.058),skin,9,5)
  if mary or signum<0:
   var tip=wrist+Y*.134-basis.x*signum*.017
   b.rod(wrist,tip,.049,skin,.033,8)
   b.egg(tip,Vector3(.038,.037,.034),skin,7,4)
 # Turn the faces towards the swaddled infant.
 var orig=p+Y*h+Z*.046
 var orient=Basis(Y,s*.521)*Basis(X,.303)
 var front=orient.z
 var right=orient.x
 var up=orient.y
 _halo(g,orig-front*.165,.311,orient)
 b.egg(orig-front*.082,Vector3(.223,.237,.211),HAIR,14,8)
 b.egg(orig,Vector3(.198,.22,.188),skin,16,9)
 if mary:
  # White veil, with loose folds sweeping past the shoulders.
  for i in 18:
   var v=[]
   for j in [i,i+1]:
    var a=-.34+3.82*j/18.
    var d=right*cos(a)+Y*sin(a)
    v.append(orig+d*.231+front*.132)
    v.append(orig+d*.263-front*.084)
    v.append(orig+right*cos(a)*.318-Y*.437-front*.226)
   b.face(v[0],v[1],v[4],v[3],CREAM)
   b.face(v[1],v[2],v[5],v[4],Color("e7e8fc"))
   b.rod(v[0],v[3],.009,GOLD,-1,5)
 else:
  b.egg(orig-up*.134+front*.041,Vector3(.195,.143,.147),HAIR,14,7)
  b.egg(orig-up*.082+front*.121,Vector3(.149,.077,.09),skin,12,7)
  b.egg(orig+up*.147,Vector3(.227,.119,.19),HAIR,14,7)
  for i in 6:
   var a=i*.582
   b.egg(orig+right*cos(a)*.158+front*sin(a)*.123+up*.169,Vector3(.078,.089,.079),HAIR,8,5)
 var offset=.024 if !mary else 0.
 b.egg(orig+front*(.183+offset*.51)-up*.023,Vector3(.032,.044,.034),skin.lightened(.1),8,5)
 for signum in [-1.,1.]:
  var eye=orig+right*.079*signum+up*.013+front*.177
  b.egg(eye,Vector3(.018,.023,.016),HAIR,7,5)
  b.rod(eye+up*.047-right*.03*signum,eye+up*.039+right*.026*signum-front*.016,.009,HAIR,.006,5)
  var mouth=orig+front*(.174+offset*.97)-up*.099
  b.rod(mouth,mouth+right*.042*signum+up*.015,.008,Color("a14335"),.006,5)
  if !mary:
   b.rod(orig+front*.218-up*.054,orig+front*.188-up*.074+right*signum*.093,.021,HAIR,.011)

static func _manger(b,c,g,rng):
 var p=Vector3(0,.534,.555)
 for signum in [-1.,1.]:
  var q=p+X*.32*signum
  for s in [-1.,1.]:
   b.rod(q-Y*.38+Z*.247*s,q+Y*.063-Z*.216*s,.039,TEAK,-1,5)
  b.rod(q+Z*.211+Y*.046,q-Z*.211+Y*.046,.031,BAMBOO)
  b.box(p+Z*.157*signum-Y*.054,Vector3(.817,.211,.039),TEAK,Basis(X,.53*signum))
  b.box(p+Z*.218*signum+Y*.041,Vector3(.859,.043,.051),BAMBOO)
 b.egg(p,Vector3(.459,.118,.251),STRAW[1],14,7)
 for i in 99:
  var a=i*TAU/99.
  var d=X*cos(a)+Z*sin(a)
  var v=p+X*.33*cos(a)+Z*.148*sin(a)+Y*.056
  var end=v+d*rng.randf_range(.079,.166)+Y*rng.randf_range(-.073,.098)
  var w=Y.cross(d)*.024
  b.face(v-w,v+w,end+w*.3,end-w*.3,STRAW[i%5])
 # A swaddled figure nestled in a white blanket with a gilt border.
 var orig=p+Y*.202+X*.202-Z*.013
 var orient=Basis(X,-.452)*Basis(Z,-.213)
 var front=orient.z
 var up=orient.y
 var right=orient.x
 var skin=Color("f7b879")
 _halo(g,orig-front*.076,.156,orient)
 c.egg(p+Y*.127-X*.063,Vector3(.286,.137,.152),CREAM,14,6)
 c.rod(p+Y*.131+X*.032,p+Y*.132+X*.078,.149,GOLD,.141,14)
 c.egg(p+Y*.136-X*.238,Vector3(.126,.108,.117),Color("ffeedc"),12,6)
 c.egg(orig-front*.028,Vector3(.131,.121,.127),HAIR,14,8)
 c.egg(orig,Vector3(.119,.116,.116),skin,14,8)
 for side in [-1.,1.]:
  var closed=orig+right*.051*side+front*.103
  c.rod(closed-right*.014,closed+right*.017,.006,HAIR,-1,5)
  var corner=orig+front*.109-up*.043
  c.rod(corner,corner+right*.021*side+up*.007,.004,Color("983a33"),-1,5)
 c.egg(orig+front*.115-up*.013,Vector3.ONE*.011,skin.lightened(.18),7,4)

static func _animals(c):
 for s in [-1.,1.]:
  var p=Vector3(1.162*s,.163,.149)
  var basis=Basis(Y,-s*.499)
  var skin=Color("623d32") if s<0 else Color("d9ab81")
  var wool=Color("fff4dc")
  for side in [-1.,1.]:
   for turn in [-1.,1.]:
    var q=p+basis*Vector3(.119*side,0,.136*turn)
    c.rod(q,q+Y*.283,.037,skin,.06)
    c.rod(q,q+Y*.057,.045,HAIR)
  c.egg(p+Y*.292,Vector3(.248,.209,.319),wool,12,6)
  for j in 9:
   var a=TAU*j/9.
   c.egg(p+Y*.379+X*cos(a)*.141+Z*sin(a)*.213,Vector3.ONE*.109,wool,7,4)
  var head=p+Y*.468+basis.z*.267
  c.egg(head,Vector3(.145,.166,.148),skin,11,6)
  c.egg(head-Y*.061+basis.z*.095,Vector3(.11,.085,.101),skin.lightened(.21))
  c.egg(head+Y*.124,Vector3(.142,.073,.135),wool)
  for side in [-1.,1.]:
   var ear=head+Y*.076+basis.x*.124*side
   c.rod(ear,ear+basis.x*.119*side-Y*.074,.057,skin,.021)
   c.egg(head+basis*Vector3(.071*side,.031,.125),Vector3.ONE*.018,Color("27180e"),7,4)
   c.egg(head+basis*Vector3(.029*side,-.065,.193),Vector3.ONE*.011,HAIR,6,3)
