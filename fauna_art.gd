extends RefCounted
# Village mammals. All pivots are in a right-handed, -Z forward frame and
# scale uniformly from the height of the withers. No imported assets.
const Builder=preload("res://craft.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const HOOF=Color("392a24")
const IRIS=Color("2c211f")
const WHITE=Color("f5e4c2")
const ROSE=Color("be7961")
const RUST=Color("a34221")
const HEMP=Color("b95931")
const GOLD=Color("d8a043")
var b=Builder.new()

func ball(p,r,c,n=10):
 b.egg(p,r,c,n,6 if n>8 else 4)

func tube(path,r,c,n=8):
 for i in range(1,path.size()):b.rod(path[i-1],path[i],r[i-1],c if c is Color else c[i-1],r[i],n)

# Tapered, shaded elliptical sections along the spine. The back and ribs
# meet at the same vertices, preserving the flank profile in side view.
func shell(rows,coat,belly,r):
 var previous=[]
 # Pigmentation follows the hide. Stripes painted onto the vertices cannot
 # lift off the back when seen along the spine or cast rod-shaped shadows.
 var steps=32 if r.squirrel else 20
 var slices=7 if r.cat else 1
 for k in range(1,rows.size()):
  for l in range(0 if k==1 else 1,slices+1):
   var ring=[]
   var u=float(l)/slices
   var row=[]
   for d in 4:row.append(lerpf(rows[k-1][d],rows[k][d],u))
   for i in steps:
    var a=i*TAU/steps
    ring.append(Vector3(sin(a)*row[2],row[1]+cos(a)*row[3],row[0]))
   if previous:
    for i in steps:
     var j=(i+1)%steps
     var a=(i+.5)*TAU/steps
     var top=cos(a)
     var c=coat.lerp(belly,smoothstep(.06,.68,-top))
     if r.cat:
      var z=(previous[i].z+ring[i].z)*.5
      var stripe=absf(fposmod(z+.12-.076*top+.013*sin(15.*z),.16)-.08)
      var ink=1.-smoothstep(.005,.012+.026*maxf(.0,top),stripe)
      c=c.darkened(.42*ink*smoothstep(-.06,.4,top))
     elif r.squirrel:
      var line=mini(i,steps-1-i)
      if line in [0,4]:c=c.lerp(WHITE,.91)
      elif line in [1,3,5]:c=c.darkened(.34)
     elif top>.62:
      c=c.darkened(.085*smoothstep(.62,1.,top))
     b.face(previous[i],ring[i],ring[j],previous[j],c)
   previous=ring

func make(parent,kind,origin,size,coat):
 var bovine=kind=="Ox" or kind=="Cow"
 var ox=kind=="Ox"
 var cat=kind=="Cat"
 var root=Node3D.new()
 root.name=kind
 parent.add_child(root)
 root.position=origin
 root.scale=Vector3.ONE*size
 var r={"root":root,"height":size,"coat":coat,"ox":ox,"cat":cat,"bovine":bovine,"squirrel":kind=="Squirrel","kind":kind,"ears":[],"eyes":[],"tail":[],"legs":[]}
 b.anatomical=true
 var shadow=coat.darkened(.23)
 var flank=coat.lerp(WHITE,.53)
 var ivory=Color("eee0cb")
 if bovine:
  shell([[-.646,.10,.018,.026],[-.562,-.003,.169,.226],[-.419,-.035,.219,.309],[-.23,-.045,.236,.323],[.10,-.07,.269,.336],[.325,-.035,.241,.296],[.49,-.048,.208,.289],[.598,-.053,.141,.241],[.637,.02,.009,.06]],coat,flank,r)
  # Withers, zebu hump, dewlap and belly.
  ball(Vector3(0,.211,-.346),Vector3(.173,.213 if ox else .113,.221),shadow if ox else coat)
  ball(Vector3(0,-.15,-.491),Vector3(.083,.24,.126),flank)
  if not ox:
   ball(Vector3(0,-.329,.232),Vector3(.133,.125,.148),Color("be846c"))
   for side in [-1,1]:
    for h in [.19,.276]:
     b.rod(Vector3(side*.055,-.401,h),Vector3(side*.075,-.5,h),.024,ROSE,.014)
  for side in [-1,1]:
   ball(Vector3(.154*side,-.064,.417),Vector3(.092,.22,.149),coat)
 else:
  shell([[-.62,.10,.01,.01],[-.471,.082,.153,.187],[-.327,.04,.202,.252],[-.08,.012,.183,.226],[.12,.006,.172,.193],[.353,.059,.208,.263],[.495,.043,.166,.237],[.582,.06,.012,.018]],coat,ivory if cat else Color("e6d6a9"),r)
 r.body=b.flush(root)
 var L=.613 if bovine else .27
 var neck_color=shadow if ox else coat
 b.rod(Vector3.ZERO,-Z*L,.171 if bovine else .192,neck_color,.103 if bovine else .135,12)
 if bovine:
  ball(Vector3(0,-.128,-L*.42),Vector3(.064,.091,L*.405),flank)
  b.ring(-Z*L*.50,X,Y,.167,.014,HEMP,18)
  b.rod(Vector3(0,-.157,-L*.50),Vector3(0,-.225,-L*.50),.021,HOOF)
  b.rod(Vector3(0,-.196,-L*.50),Vector3(0,-.272,-L*.50),.023,GOLD,.059)
  ball(Vector3(0,-.282,-L*.50),Vector3.ONE*.02,HOOF,7)
 else:
  ball(-Z*.071+Y*.028,Vector3(.222,.217,.202),coat)
 r.neck=b.flush(r.body,Vector3(0,.031,-.473) if bovine else Vector3(0,.102,-.38))
 if bovine:
  ball(Vector3(.0,.0,-.055),Vector3(.136,.154,.152),coat,13)
  tube([Vector3(.0,.0,-.06),Vector3(.0,-.063,-.229),Vector3(.0,-.078,-.312)],[.129,.085,.092],coat,13)
  ball(Vector3(0,-.086,-.30),Vector3(.103,.082,.083),flank,12)
  ball(Vector3(0,-.084,-.348),Vector3(.096,.066,.046),HOOF,12)
  tube([Vector3(0,.151,-.058),Vector3(0,.113,-.138),Vector3(0,.039,-.196),Vector3(0,.016,-.245)],[.031,.028,.016,.004],ivory)
  for s in [-1.,1.]:
   ball(Vector3(.052*s,-.069,-.383),Vector3(.023,.013,.012),Color("110d0c"),8)
   var horn=[Vector3(.089*s,.083,.013),Vector3(.16*s,.135,.017),Vector3(.212*s,.242,.029),Vector3(.168*s,.367,.018),Vector3(.133*s,.4,-.005)]
   if not ox:
    for i in range(1,horn.size()):horn[i]=horn[0].lerp(horn[i],.381)
   tube(horn,[.052,.039,.029,.014,.002],[Color("ae9074"),Color("dac19c"),Color("6c503d"),HOOF])
   b.rod(Vector3(.123*s,-.012,-.035),Vector3(.091*s,-.118,-.258),.009,HEMP)
   b.rod(Vector3(.09*s,-.124,-.262),Vector3(.055*s,.008,-.271),.01,HEMP)
   b.rod(Vector3(.055*s,.008,-.271),Vector3.ZERO-Z*.272+Y*.011,.011,HEMP)
 else:
  ball(Vector3(.0,.04,-.032),Vector3(.222,.213,.233),coat,13)
  if cat:
   for s in [-1.,1.]:
    ball(Vector3(.058*s,-.026,-.223),Vector3(.084,.069,.073),WHITE)
    for i in 3:
     var start=Vector3(.09*s,-.021-i*.017,-.26)
     b.rod(start,start+Vector3(.223*s,.011-i*.027,-.042),.0042,WHITE,.002,4)
    tube([Vector3(.092*s,.212,-.126),Vector3(.073*s,.176,-.19),Vector3(.044*s,.121,-.243)],[.025,.019,.007],shadow,7)
    tube([Vector3(.201*s,.10,-.108),Vector3(.21*s,.056,-.12),Vector3(.182*s,-.006,-.15)],[.016,.014,.003],shadow,7)
  else:
   tube([Vector3(0,0,-.091),Vector3(0,-.027,-.32)],[.162,.046],flank)
  ball(Vector3(0,.005,-.288 if cat else -.311),Vector3(.042,.021,.028),ROSE if cat else HOOF,8)
 r.head=b.flush(r.neck,-Z*L)
 for s in [-1.,1.]:
  if bovine:
   ball(Vector3(.086*s,-.026,0),Vector3(.117,.048,.058),coat)
   ball(Vector3(.107*s,-.027,-.017),Vector3(.080,.031,.049),ROSE)
  elif cat:
   var p=Vector3(.060*s,.199,.009)
   var q=Vector3(-.105*s,0,-.056)
   var a=Vector3(.088*s,0,-.009)
   var d=Vector3(0,.014,.119)
   for edge in [[q,a],[a,d],[d,q]]:b.face(p,edge[0],edge[1],p,coat)
   b.face(Vector3(.045*s,.15,-.008),q*.68-Z*.024,a*.67-Z*.016,Vector3(.045*s,.15,-.008),ROSE)
  else:
   ball(Y*.054,Vector3(.076,.102,.051),shadow)
   ball(Y*.058-Z*.029,Vector3(.052,.072,.026),ROSE)
  r.ears.append(b.flush(r.head,Vector3(.099*s,.061,.011) if bovine else Vector3(.129*s,.172,-.009)))
  var p=Vector3(s*.112,.045,-.137) if bovine else Vector3(.096*s,.076,-.228)
  var k=.62 if bovine else 1.
  ball(Vector3.ZERO,Vector3(.047,.046,.032)*k,Color("c89537") if cat else IRIS)
  if cat:ball(-Z*.017,Vector3(.017,.044,.022),IRIS)
  ball(Vector3(.009,.014,-.029)*k,Vector3.ONE*.009*k,Color.WHITE,7)
  r.eyes.append(b.flush(r.head,p,s*-.47))
 ball(-Z*.056,Vector3(.078,.041,.126) if bovine else Vector3(.094,.06,.09),flank)
 r.jaw=b.flush(r.head,Vector3(0,-.135,-.173) if bovine else Vector3(0,-.079,-.159))
 preload("res://fauna_tail.gd").make(r,b.material)
 for i in 4:
  var rear=i>=2
  var side=1. if i%2 else -1.
  var thick=.121 if rear else .097
  if r.squirrel:thick*=.79
  var limb=coat if i!=0 or not cat else WHITE
  var start=Vector3((.151 if bovine else .125)*side,-.075,.382 if rear else -.379)
  b.rod(Vector3.ZERO,-Y*.331,thick,limb,.057,10)
  ball(-Y*.057,Vector3(thick,.181,thick*1.22),limb)
  ball(-Y*.331,Vector3(.068,.072,.063),limb,8)
  var thigh=b.flush(r.body,start)
  b.rod(Vector3.ZERO,-Y*.321,.055,limb,.037)
  ball(-Y*.261,Vector3(.046,.053,.044),limb,8)
  var shin=b.flush(r.body)
  var hock=null
  if rear:
   ball(Vector3.ZERO,Vector3(.049,.057,.057),limb,8)
   b.rod(Vector3.ZERO,-Y*.204,.043,limb,.034)
   ball(-Y*.165,Vector3(.042,.046,.041),limb,8)
   hock=b.flush(r.body)
  # The pastern overlaps the toes and the shin through ankle rotation.
  ball(Vector3(0,-.009,0),Vector3(.042,.051,.046),limb,9)
  if bovine:
   for j in [-1.,1.]:
    ball(Vector3(j*.029,-.047,-.016),Vector3(.033,.053,.086),HOOF,9)
  else:
   ball(Vector3(0,-.053,-.037),Vector3(.066,.044,.093),WHITE if cat else flank,9)
   for j in [-1.,0.,1.]:ball(Vector3(j*.033,-.065,-.096),Vector3(.024,.028,.041),flank,6)
  r.legs.append({"upper":thigh,"lower":shin,"hock":hock,"foot":b.flush(r.body),"rear":rear,"origin":start})
 return r
