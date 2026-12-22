extends RefCounted
# Day one is a Monday in December. Use UTC calendar arithmetic throughout
# so midnight, sleep and save loading agree regardless of the host timezone.
const MONTHS=["January","February","March","April","May","June","July","August","September","October","November","December"]
const MALAYALAM=["ജനുവരി","ഫെബ്രുവരി","മാർച്ച്","ഏപ്രിൽ","മേയ്","ജൂൺ","ജൂലൈ","ഓഗസ്റ്റ്","സെപ്റ്റംബർ","ഒക്ടോബർ","നവംബർ","ഡിസംബർ"]
const WEEK=["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"]
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const INK=Color("241a17")
const TEAK=Color("693922")
const GOLD=Color("daa957")
const RED=Color("952722")
const PAPER=Color("ffefcf")
const CENTRE=Vector3(.55,2.237,-2.778)
const PAGE=Vector3(-.548,2.029,-2.895)
var root:Node3D
var hour
var minute
var bob
var month
var date
var weekday
var shown=-1

static func calendar(day):
 var start=Time.get_unix_time_from_datetime_dict({"year":1985,"month":12,"day":2})
 return Time.get_date_dict_from_unix_time(start+(maxi(1,day)-1)*86400)

func _label(at,size,tint):
 var label=Label3D.new()
 label.font_size=64
 label.pixel_size=size
 label.position=at
 label.modulate=tint
 label.outline_size=0
 label.double_sided=false
 label.shaded=true
 root.add_child(label)
 return label

func _hand(length,width,z):
 var c=Craft.new()
 var a=U*length
 c.face(-X*width-U*.026,X*width-U*.026,X*width*.37+a,-X*width*.37+a,INK)
 c.face(a-X*width*.95-U*.014,a+X*width*.95-U*.014,a+U*.008,a+U*.008,INK)
 return c.flush(root,CENTRE+Z*z)

func _dial(c):
 var centre=CENTRE
 c.box(centre-U*.19-Z*.103,Vector3(.54,.941,.122),TEAK)
 c.box(centre-U*.391-Z*.037,Vector3(.423,.442,.012),INK)
 for h in [.288,-.65]:
  c.box(centre+U*h-Z*.091,Vector3(.602,.051,.168),TEAK.darkened(.27))
  c.box(centre+U*h-Z*.003,Vector3(.563,.011,.008),GOLD)
 for s in [-1.,1.]:
  var at=centre+X*.237*s-Z*.018
  c.rod(at-U*.631,at+U*.272,.024,TEAK.lightened(.18))
  for h in [-.586,-.29,.237]:c.rod(at+U*h,at+U*(h+.023),.029,GOLD)
 c.rod(centre-Z*.046,centre,.229,PAPER,.229,48)
 c.ring(centre,X,U,.232,.013,GOLD,48)
 c.ring(centre+Z*.003,X,U,.22,.003,INK,48)
 for i in 60:
  var dir=Basis(Z,-TAU*i/60.)
  var tick=centre+dir.y*.202+Z*.004
  c.box(tick,Vector3(.009 if i%5==0 else .003,.024 if i%5==0 else .012,.002),INK,dir)
 # Inlaid Roman numerals turn with the chapter ring.
 var roman=["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"]
 for i in 12:
  var dir=Basis(Z,-TAU*i/12.)
  var text=roman[i]
  var p=centre+dir.y*.161+Z*.006
  for j in text.length():
   var q=p+dir.x*((j-(text.length()-1)*.5)*.024)
   var lower=.009 if text[j]=="X" else 0.
   var upper=.009 if text[j]!="I" else 0.
   for sign0 in [-1.,1.]:
    var a=q-dir.y*.017-dir.x*lower*sign0
    var b=q+dir.y*.017+dir.x*upper*sign0
    var w=dir.x*.0026
    c.face(a-w,a+w,b+w,b-w,INK)
    if text[j]=="I":break
 c.rod(centre+Z*.023,centre+Z*.031,.014,GOLD,.011,14)

func _build(g):
 # Only the nearest hall needs a moving assembly. Share it across streamed
 # interiors and keep it outside the mirrored furniture transform.
 root=Node3D.new()
 root.name="Hall clock and tear-off calendar"
 g.add_child(root)
 var c=Craft.new()
 _dial(c)
 c.box(PAGE-Z*.032,Vector3(.57,.752,.05),PAPER)
 c.box(PAGE+U*.257-Z*.006,Vector3(.58,.19,.008),RED)
 c.box(PAGE+U*.366-Z*.002,Vector3(.596,.03,.021),INK)
 c.box(PAGE-U*.219,Vector3(.503,.007,.004),RED)
 for side in [-1.,1.]:
  c.rod(PAGE+U*.37+X*.186*side,PAGE+U*.468,.006,INK)
  c.box(PAGE+X*.269*side-U*.104,Vector3(.005,.49,.003),RED)
 c.flush(root)
 hour=_hand(.11,.011,.012)
 minute=_hand(.183,.006,.019)
 g.village_clock.bind_face(hour,minute,Z,"home")
 var p=Craft.new()
 p.rod(Vector3.ZERO,-U*.48,.008,GOLD)
 p.rod(-U*.47,-U*.47+Z*.013,.081,GOLD,.067,24)
 p.ring(-U*.47+Z*.014,X,U,.053,.004,TEAK,22)
 bob=p.flush(root,CENTRE-Z*.021)
 month=_label(PAGE+U*.26+Z*.004,.00184,PAPER)
 month.font=preload("res://fonts/board.tres")
 month.language="ml"
 date=_label(PAGE-U*.021+Z*.004,.0055,INK)
 weekday=_label(PAGE-U*.289+Z*.004,.00138,RED)

func tick(g,near,clock):
 var closest=8.*8.
 var room
 for h in near:
  var delta=(h.frame*CENTRE).distance_squared_to(g.actor.position)
  if delta<closest:
   room=h
   closest=delta
 if not room:
  if root:root.hide()
  return
 if not root:_build(g)
 root.show()
 if root.transform!=room.frame:root.transform=room.frame
 bob.rotation.z=.174*sin(clock*PI*1.54)
 if shown==g.day:return
 shown=g.day
 var now=calendar(shown)
 month.text=MALAYALAM[now.month-1]
 month.pixel_size=minf(.00184,.506/month.font.get_string_size(month.text,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x)
 date.text=str(now.day)
 date.pixel_size=minf(.0055,.485/ThemeDB.fallback_font.get_string_size(date.text,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x)
 date.modulate=RED if now.weekday==0 else INK
 weekday.text=WEEK[now.weekday].to_upper()
 weekday.pixel_size=minf(.00138,.495/ThemeDB.fallback_font.get_string_size(weekday.text,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x)

func prompt(g,h,q):
 if absf(q.x)>1.12 or q.z> -1.08 or q.z< -2.84:return false
 var facing=-g.hero.root.global_basis.z.normalized()
 if facing.dot(-h.frame.basis.z)<.62:return false
 g.prompt="Read wall clock and calendar"
 return true

func inspect(g,_h):
 var now=calendar(g.day)
 var stamp="%s, %d %s"%[WEEK[now.weekday],now.day,MONTHS[now.month-1]]
 var rows=[["Step back",g.stay]]
 if g.get("events"):rows.append(["Village calendar",g.events.open.bind(g)])
 g.menu("Wall clock   ·   "+g.msg_time()+"\n"+stamp+"   ·   Day "+str(g.day),rows)
