extends RefCounted

# The simulations use metres relative to the centre spot. Keep all markings,
# the two balls and their shadows in the same space as the touchlines.
const Craft=preload("res://craft.gd")
const CENTER=Vector3(-34.,.465,-67.)
const KIT=Vector3(-20.9,.44,-58.2)
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const CHALK=Color("f2e4bc")
const TIMBER=Color("a36839")
var ground
var football
var cricket
var leather
var tennis
var shadow
var marker
var tracker
var posts:StaticBody3D
var field=""
var patches=[]

static func stripe(b,a,d,width=.064,tint=CHALK):
 var across=(d-a).cross(U).normalized()*width*.5
 b.face(a-across,a+across,d+across,d-across,tint)

static func hoop(b,at,r,w,tint):
 var p=at+r*X
 for j in range(1,49):
  var q=at+r*(cos(j*TAU/48.)*X+sin(j*TAU/48.)*Z)
  stripe(b,p,q,w,tint)
  p=q

static func disc(b,p,rx,rz,c,n=10):
 var a=p+X*rx
 for j in range(1,n+1):
  var d=p+cos(j*TAU/n)*X*rx+sin(j*TAU/n)*Z*rz
  b.face(p,a,d,p,c)
  a=d

# Fade the outer metre into the real ground by dropping a scalloped fringe
# through it. The whole surface stays opaque and uses the scenery draw call.
static func _turf(noise,p):
 var x=absf(p.x)
 var z=absf(p.z)
 var n=noise.get_noise_2d(p.x,p.z)
 var speck=noise.get_noise_2d(p.x*4.5,p.z*4.5)
 var margin=minf(15.8-x,10.65-z)+.49*n+.27*speck
 var edge=smoothstep(-.22,1.12,margin)
 var track=.71*exp(-z*z*.25)
 var worn=track+.58*exp(-p.length_squared()*.082)+.95*exp(-Vector2(x-13.,p.z).length_squared()*.098)
 var soil=smoothstep(.43,1.28,worn+.58*n+.26*speck)
 var shade=clampf(.48+.58*n+.36*speck,0.,1.)
 var lawn=Color("274524").lerp(Color("6a793c"),shade)
 var earth=Color("774326").lerp(Color("b77d4c"),shade)
 var tint=Color("354e24").lerp(lawn.lerp(earth,soil),edge)
 p.y=lerpf(-.064,-.012,smoothstep(-.04,.67,margin))
 return [p,tint]

static func _strip(b,previous,row,colors):
 for k in range(1,row.size()):
  var start=b.vertices.size()
  b.face(previous[0][k-1],previous[0][k],row[k],row[k-1],previous[1][k-1])
  b.colors[start+1]=previous[1][k]
  b.colors[start+2]=colors[k]
  b.colors[start+3]=colors[k-1]

# Vary both shoulders of the footpath, rounding the turns at the classroom
# veranda and at the gap at the end of the bamboo rail.
static func _path(b,rng,points):
 var prev=[]
 for i in range(1,points.size()):
  var a=points[i-1]
  var d=points[i]
  var tangent=a.direction_to(d)
  var steps=ceili(a.distance_to(d)*2.8)
  for j in range(0 if i==1 else 1,steps+1):
   var p=a.lerp(d,float(j)/steps)
   var cross=tangent.cross(U)
   if j==steps and i+1<points.size():cross=(tangent+d.direction_to(points[i+1])).normalized().cross(U)
   p+=cross*(.086*sin(p.x*1.1+p.z*.77))
   var row=[]
   var colors=[]
   for k in [-1.,-.57,0.,.57,1.]:
    var fade=absf(k)
    var width=.76+.073*cos(p.z+p.x)+rng.randf_range(-.078,.084)
    row.append(p+cross*k*width-U*(.009 if fade<1. else .043))
    var c=Color("a76238").lerp(Color("804623"),fade*.68)
    if fade==1.:c=Color("495527")
    colors.append(c*rng.randf_range(.84,1.11))
   if not prev.is_empty():_strip(b,prev,row,colors)
   prev=[row,colors]

func build(g):
 ground=Node3D.new()
 ground.name="Kadavu school • maidan"
 g.add_child(ground)
 ground.position=CENTER
 var b=Craft.new()
 var rng=RandomNumberGenerator.new()
 rng.seed=5047
 # The worn strip is wide through the centre and in both goal mouths.
 var noise=FastNoiseLite.new()
 noise.frequency=.26
 var prev=[]
 for i in range(-32,34):
  var row=[]
  var colors=[]
  for j in range(-22,23):
   var a=Vector3(i*.5,0.,j*.5)
   var sample=_turf(noise,a)
   row.append(sample[0])
   colors.append(sample[1])
   if sample[0].y<-.015 or rng.randf()>.32:continue
   var p=a+Vector3(rng.randf_range(-.22,.22),-.009,rng.randf_range(-.22,.22))
   var tint=sample[1]
   disc(b,p,rng.randf_range(.021,.125),rng.randf_range(.016,.058),tint.darkened(rng.randf_range(.06,.23)),6)
   if tint.g>tint.r and (absf(p.x)>13. or absf(p.z)>8.):
    for k in 3:b.face(p,p+X*.018,p+Vector3(k*.043-.04,.093,0),p,tint.lightened(.075))
  if not prev.is_empty():_strip(b,prev,row,colors)
  prev=[row,colors]
 # Chalk hopscotch along the south touchline, away from the bus bay.
 var base=Z*11.48
 for j in 9:
  var a=base-X*j*.61
  var w=.34 if j in [0,1,4,7,8] else .68
  for side in [-1,1]:stripe(b,a+Z*w*side,a+Z*w*side-X*.61,.04)
  if w>.4:stripe(b,a,a-X*.61,.04)
  stripe(b,a-Z*w,a+Z*w,.04)
  stripe(b,a-X*.61-Z*w,a-X*.61+Z*w,.04)
 for j in 2:
  var p=Vector3(-5.+j*10.,0.,-10.86)
  g.solid(CENTER.x+p.x,CENTER.z+p.z,4.,.38,.47,CENTER.y-.02)
  b.box(p+U*.4,Vector3(4.,.1,.38),Color("775032"))
  for side in [-1,1]:b.box(p+X*side*1.56+U*.19,Vector3(.16,.4,.31),TIMBER)
 for side in [-1,1]:
  for end in [-1,1]:
   var p=14.28*X*side+9.27*Z*end
   b.rod(p,p+U*1.,.023,TIMBER)
   b.face(p+U,p+U+X*.33-Z*.11,p+U*.78+X*.31-Z*.11,p+U*.78,Color("d69139"))
 # Wrap round the school first, crossing above the coach turning circle.
 _path(b,rng,[Vector3(-13.,0.,24.2),Vector3(23.8,0.,24.2),Vector3(24.8,0.,23.85),Vector3(25.2,0.,22.8),
  Vector3(25.2,0.,13.7),Vector3(24.85,0.,12.63),Vector3(23.7,0.,12.24),Vector3(17.,0.,12.24),
  Vector3(15.82,0.,11.86),Vector3(15.34,0.,10.9),Vector3(15.34,0.,8.86)])
 # Connect the main gate, staff room and assembly yard to the same lane.
 var link=[]
 for j in 14:
  var x=-10.+j*.51
  link.append(Vector3(x,g.surface_height(x,-42.7)+.032,-42.7)-CENTER)
 _path(b,rng,link)
 _path(b,rng,[Vector3(-6.5,.004,24.2),Vector3(-6.5,.004,29.2)])
 _path(b,rng,[Vector3(10.,.003,24.2),Vector3(10.,.003,33.8)])
 var kit=KIT-CENTER
 b.box(kit+U*.189,Vector3(.92,.38,.53),Color("603e28"))
 for j in [-1,1]:b.box(kit+X*.32*j+U*.19,Vector3(.047,.399,.55),Color("303932"))
 b.egg(kit+X*.21+U*.52,Vector3.ONE*.123,CHALK)
 for j in 2:
  var p=kit-X*(.23-j*.139)
  b.box(p+U*.44,Vector3(.122,.46,.05),Color("daad71"))
  b.rod(p+U*.66,p+U*.93,.023,Color("58302a"))
 g.solid(KIT.x,KIT.z,.94,.55,.43,KIT.y-.04)
 # Bamboo fence between the turning lane and the playing area.
 g.solid(CENTER.x+16.5,CENTER.z-1.4,.116,18.7,.96,CENTER.y-.035)
 for j in 11:
  var foot=X*16.5+Z*(7.9-1.86*j)
  b.rod(foot-U*.07,foot+U*.92,.047,TIMBER)
  if j>0:
   for y in [.34,.79]:b.rod(foot+U*y,foot+U*y+Z*1.86,.031,Color("b1884d"))
 b.flush(ground).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 posts=StaticBody3D.new()
 posts.name="Goalposts"
 ground.add_child(posts)
 _goals(b)
 football=b.flush(ground)
 _wicket(b)
 cricket=b.flush(ground)
 b.anatomical=true
 b.egg(Vector3.ZERO,Vector3.ONE*.112,Color("ffefcc"),14,9)
 for axis in [X,U,Z,-X,-U,-Z]:
  b.egg(axis*.086,Vector3.ONE*.046,Color("242529"),7,5)
 leather=b.flush(ground)
 leather.scale=Vector3.ONE*1.26
 b.egg(Vector3.ZERO,Vector3.ONE*.057,Color("b8291a"),10,7)
 b.ring(Vector3.ZERO,X,U,.057,.005,CHALK,16)
 tennis=b.flush(ground)
 tennis.scale=Vector3.ONE*1.53
 b.anatomical=false
 disc(b,Vector3.ZERO,.15,.135,Color("503729"))
 shadow=b.flush(ground)
 shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for j in 6:
  var patch=shadow.duplicate()
  ground.add_child(patch)
  patch.scale=Vector3(2.1,1.,1.66)
  patches.append(patch)
 hoop(b,Vector3.ZERO,.47,.099,Color("ffdb58"))
 marker=b.flush(ground)
 marker.material_override=b.material.duplicate()
 marker.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # A slim two-tone ring follows the landing point only in player matches.
 hoop(b,Vector3.ZERO,.245,.073,Color("33281f"))
 hoop(b,U*.002,.245,.042,Color("fff6d9"))
 tracker=b.flush(ground)
 tracker.material_override=marker.material_override
 tracker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 select("")

func _goals(b):
 stripe(b,-Z*9.,Z*9.)
 hoop(b,Vector3.ZERO,2.5,.07,CHALK)
 disc(b,U*.001,.13,.13,CHALK)
 for side in [-1,1]:
  var at=X*14.*side
  stripe(b,at-Z*9.,at+Z*9.)
  stripe(b,Z*side*9.-X*14.,Z*side*9.+X*14.)
  stripe(b,at-X*side*3.8-Z*4.35,at-X*side*3.8+Z*4.35)
  for end in [-1,1]:
   var post=at+Z*2.*end
   stripe(b,at+Z*end*4.35,at-X*side*3.8+Z*end*4.35)
   var block=CollisionShape3D.new()
   block.shape=CylinderShape3D.new()
   block.shape.radius=.062
   block.shape.height=1.95
   block.position=post+U*.975
   posts.add_child(block)
   b.rod(post,post+U*1.95,.058,CHALK)
   b.rod(post+U*1.95,post+X*side*1.12,.032,TIMBER)
  b.rod(at-Z*2.+U*1.95,at+Z*2.+U*1.95,.053,CHALK)
  for k in 17:
   var p=at+Z*(k*.25-2.)
   b.rod(p+U*1.95,p+X*side*1.12,.011,CHALK,-1,3)
  for k in 8:
   var p=at+U*1.95*(k/8.)+X*side*1.12*(1.-k/8.)
   b.rod(p-Z*2.,p+Z*2.,.011,CHALK,-1,3)

func _wicket(b):
 var prev=[]
 for i in range(-20,21):
  var row=[]
  var colors=[]
  for j in range(-4,5):
   var rim=abs(j)==4 or abs(i)==20
   row.append(Vector3(i*.36,-.021 if rim else -.004,j*.33+.049*sin(i*3.7+j)))
   colors.append(Color("b47848").lerp(Color("8c552f"),.49+.37*sin(i*1.3+j*3.1)))
  if not prev.is_empty():_strip(b,prev,row,colors)
  prev=[row,colors]
 for side in [-1,1]:
  var at=X*6.*side+U*.004
  stripe(b,at-Z*1.1,at+Z*1.1)
  var crease=at-X*side*.85
  stripe(b,crease-Z*1.45,crease+Z*1.45)
  for j in [-1,1]:stripe(b,crease+Z*j*1.1,at+X*side*.78+Z*j*1.1)
  for j in [-1,0,1]:
   var p=at+Z*j*.108
   b.rod(p,p+U*.68,.027,CHALK)
   b.rod(p+U*.59,p+U*.635,.028,Color("d55423"))
  b.rod(at+U*.684-Z*.126,at+U*.684+Z*.126,.019,TIMBER)

func select(kind,live=true):
 field=kind
 cricket.visible=kind=="Cricket"
 football.visible=kind!="Cricket"
 posts.collision_layer=1 if football.visible else 0
 tracker.hide()
 tennis.visible=live and kind=="Cricket"
 leather.visible=live and kind=="Football"
 shadow.visible=live and kind!=""
 for patch in patches:patch.visible=live and kind!=""
 marker.hide()

func draw_ball(sim):
 var p=sim.ball
 for j in 6:patches[j].position=Vector3(sim.pos[j].x,.009,sim.pos[j].y)
 var obj=tennis if field=="Cricket" else leather
 var delta=p-obj.position
 if delta.length()<1. and delta.length_squared()>.000001:
  var axis=U.cross(delta)
  if axis.length_squared()>.000001:obj.rotate(axis.normalized(),delta.length()/(.057 if field=="Cricket" else .11))
 obj.position=p+U*.03
 tracker.visible=sim.controlled>=0
 tracker.position=Vector3(p.x,.022,p.z)
 shadow.position=Vector3(p.x,.011,p.z)
 shadow.scale=Vector3.ONE*clampf(1.-p.y*.12,.44,1.)
 if sim.controlled>=0:
  var foot=sim.pos[sim.controlled]
  marker.position=Vector3(foot.x,.016,foot.y)
  marker.show()
 else:marker.hide()
