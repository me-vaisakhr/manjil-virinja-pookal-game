extends RefCounted
# Indian pond heron. Keep the buff mantle folded at rest. The white
# primaries are exposed as it lifts, with the head tucked for flight.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BROWN=Color("87503d")
const UMBER=Color("583429")
const OAT=Color("f0d9ae")
const BUFF=Color("c88d56")
const INK=Color("252632")
const LORE=Color("bfbb5d")
const WHITE=Color("f7f2e6")
const OLIVE=Color("92813b")
const F=preload("res://flight_feathers.gd")
const E=preload("res://egret_art.gd")
const SOCKET=Vector3(0,.024,-.122)
# Spine profiles run from the breast to the skull, in neck space.
const WATCH=[[0.,.035],[.012,-.022],[.024,-.056],[.044,-.087],[.075,-.087],[.105,-.074],[.139,-.064],[.164,-.072],[.178,-.099],[.18,-.136]]
const STRIKE=[[0.,.035],[-.018,-.018],[-.052,-.048],[-.084,-.058],[-.109,-.076],[-.112,-.117],[-.107,-.16],[-.112,-.198],[-.13,-.222],[-.166,-.238]]
const TUCK=[[0.,.035],[-.005,-.016],[-.01,-.051],[-.009,-.083],[.003,-.103],[.023,-.106],[.043,-.096],[.055,-.087],[.065,-.104],[.063,-.127]]
var skin=E.new()
var c=preload("res://craft.gd").new()
var meshes=[]

func _neck(profile):
 var path=[]
 for i in profile.size():
  var size=[.043,.052,.046,.036,.028,.023,.022,.022,.024,.027][i]
  path.append([profile[i][0],profile[i][1],size,size])
 skin._loft(c,path,12,BUFF,OAT,true)

func _head():
 skin._loft(c,[[.002,-.061,.003,.003],[.004,-.045,.021,.024],[.005,-.024,.033,.032],[.003,.002,.035,.037],[.001,.032,.028,.032],[-.005,.057,.008,.010]],14,BUFF,WHITE)
 skin._loft(c,[[-.018,-.153,.0005,.0006],[-.012,-.105,.006,.006],[-.005,-.058,.011,.011],[0.,-.034,.016,.014]],9,Color("f2ac38"),Color("d99c4b"))
 c.rod(Vector3(0,-.012,-.106),Vector3(0,-.018,-.155),.0065,INK,.0004,7)
 c.rod(Vector3(0,.006,-.046),Vector3(0,-.008,-.12),.003,INK,.001,6)
 for s in [-1.,1.]:
  var x=X*s
  var eye=x*.032+Y*.009-Z*.026
  skin._plume(c,eye+Z*.019,eye-x*.018-Z*.037,x,.01,x*.002,LORE)
  for j in 3:
   skin._plume(c,x*(.005+.006*j)+Y*(.035-.004*j),x*(.013+.006*j)+Z*(.101-j*.013)+Y*(.022-.004*j),x+Y,.007,Y*.009,BUFF.lerp(OAT,j*.39))
  c.egg(eye,Vector3(.004,.009,.009),Color("fad848"),10,5)
  c.egg(eye+x*.002,Vector3(.003,.005,.005),INK,10,4)
  c.egg(eye+x*.004+Y*.002-Z*.002,Vector3.ONE*.0015,WHITE,5,3)

func _build():
 c.anatomical=true
 var temp=Node3D.new()
 skin._loft(c,[[.014,-.189,.004,.008],[.015,-.146,.067,.068],[-.003,-.086,.083,.089],[-.006,0.,.091,.096],[0.,.087,.078,.076],[.009,.173,.045,.042],[.012,.246,.007,.006]],16,OAT,WHITE)
 for s in [-1.,1.]:
  var x=X*s
  for i in 13:
   var t=i/12.
   var top=Vector3(.060*s,.069-.113*t,-.097+.043*t)
   var tip=Vector3((.022+.04*t)*s,.032-.091*t,.236-.088*t)
   skin._plume(c,top,tip,x+Y*.26,.022,x*.057+Y*(.033-.061*t),UMBER.lerp(BROWN,.29+.67*t))
   skin._plume(c,top-Z*.017,top.lerp(tip,.61)+x*.047,x+Y*.2,.017,x*.033+Y*.007,BUFF.lerp(BROWN,t*.86))
  for j in 6:
   var a=x*(.011*j)+Y*(.09-.004*j)-Z*.064
   skin._plume(c,a,x*(.009*j)+Y*(.052-.007*j)+Z*.254,Y,.016,Y*.019,BROWN.lerp(UMBER,.22*j))
 meshes.append(c.flush(temp).mesh)
 _neck(WATCH)
 var throat=ArrayMesh.new()
 throat.add_blend_shape("Strike")
 throat.add_blend_shape("Tuck")
 throat.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
 var base=skin._take(c)
 _neck(STRIKE)
 var down=skin._take(c,false)
 _neck(TUCK)
 throat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,[down,skin._take(c,false)])
 throat.surface_set_material(0,c.material)
 meshes.append(throat)
 _head()
 meshes.append(c.flush(temp).mesh)
 for s in [-1.,1.]:
  var ankle=Vector3(.032*s,-.15,.041)
  var toe=Vector3(.036*s,-.28,.012)
  c.rod(X*s*.027-Y*.042,ankle,.009,OLIVE,.006,7)
  c.egg(ankle,Vector3.ONE*.008,OLIVE,7,4)
  c.rod(ankle,toe,.006,OLIVE,.004,6)
  for j in [-1,0,1,2]:
   var tip=toe+Vector3(j*.033 if j<2 else -.006*s,-.001,.041 if j==2 else -.081+.022*abs(j))
   c.rod(toe,tip,.0038,OLIVE,.0016,5)
   c.rod(tip,tip+(tip-toe)*.1-Y*.002,.0017,INK,.0002,4)
 meshes.append(c.flush(temp).mesh)
 for s in [-1.,1.]:
  skin.wing(c,s)
  meshes.append(F.joint(c.flush(temp).mesh,.974,s))
 temp.free()

func make(body):
 if meshes.is_empty():_build()
 var parts=[]
 for mesh in meshes:
  var node=MeshInstance3D.new()
  body.add_child(node)
  node.mesh=mesh
  parts.append(node)
 var wings=[parts[4],parts[5]]
 for i in 2:
  wings[i].position=Vector3(.047*(2*i-1),.038,0)
  wings[i].scale=Vector3(.451,.46,.54)
  wings[i].hide()
 var rig={"body":body,"torso":parts[0],"neck":parts[1],"head":parts[2],"legs":parts[3],"wings":wings}
 pose(rig,0.,0.,0.)
 return rig

func pose(r,dip,flight,yaw):
 r.neck.position=SOCKET
 r.neck.rotation.y=yaw
 r.neck.set_blend_shape_value(0,dip)
 r.neck.set_blend_shape_value(1,flight)
 var end=Vector3(0,WATCH[-1][0],WATCH[-1][1]).lerp(Vector3(0,STRIKE[-1][0],STRIKE[-1][1]),dip).lerp(Vector3(0,TUCK[-1][0],TUCK[-1][1]),flight)
 r.head.position=SOCKET+r.neck.basis*end
 r.head.rotation=Vector3(-1.02*dip-r.body.rotation.x,yaw,0.)
 r.torso.rotation.x=-.25*dip
 r.legs.rotation.x=-1.55*flight

func flap(r,t,f):
 var open=smoothstep(0.,.08,f)*smoothstep(0.,.1,1.-f)
 var glide=smoothstep(.22,.43,f)*smoothstep(.15,.33,1.-f)
 var phase=t*TAU*3.44+r.angle
 for j in 2:
  var w=r.wings[j]
  var side=2.*j-1.
  w.rotation=Vector3(.12*cos(phase)*(1.-glide),-side*(1.-open)*1.4,side*(.14+(.96-.88*glide)*sin(phase)))
  w.scale.x=.451*lerpf(.22,1.,open)
  F.pose(w,phase,open,glide)
