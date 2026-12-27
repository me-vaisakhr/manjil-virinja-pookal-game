extends RefCounted

const U=Vector3.UP
const F=Vector3.BACK
const R=Vector3.RIGHT
const BASE=Vector3(-12.55,1.005,19.78)

# Revolve a section of the clay wall, leaving a front opening for the logs.
static func shell(c,profile,tones,opening=0.):
 for i in 48:
  var a=opening+i*(TAU-2.*opening)/48.
  var b=opening+(i+1)*(TAU-2.*opening)/48.
  var l=Vector3(sin(a),0,cos(a))
  var r=Vector3(sin(b),0,cos(b))
  for k in profile.size()-1:
   var p=profile[k]
   var q=profile[k+1]
   var tint=Color(tones[k]).darkened(.025+.025*sin(i*13.4+k))
   c.face(l*p.x+U*p.y,r*p.x+U*p.y,r*q.x+U*q.y,l*q.x+U*q.y,tint)
   if opening>0. and (i==0 or i==47):
    var d=l if i==0 else r
    var mid=d*.27+U*.095
    c.face(mid,d*p.x+U*p.y,d*q.x+U*q.y,mid,Color("93472b"))

static func build(parent):
 var c=preload("res://craft.gd").new()
 shell(c,[Vector2(.35,0),Vector2(.349,.025),Vector2(.318,.169),Vector2(.302,.192),Vector2(.28,.2),Vector2(.23,.2),Vector2(.211,.18),Vector2(.203,0),Vector2(.35,0)],
 ["673520","aa5836","bd7048","ad603c","6b3524","39221c","201817","34221a"],.61)
 c.rod(U*.001,U*.009,.254,Color("302422"),.248,36)
 for angle in [1.02,PI,TAU-1.02]:
  var foot=Vector3(sin(angle),0,cos(angle))*.232
  c.rod(foot+U*.188,foot+U*.25,.055,Color("34201b"),.04,12)
 # Soot fades out towards the everted lip of the earthen pot.
 shell(c,[Vector2(0,.19),Vector2(.13,.2),Vector2(.205,.227),Vector2(.254,.264),Vector2(.282,.306),Vector2(.295,.356),Vector2(.293,.403),Vector2(.279,.444),Vector2(.251,.477),Vector2(.205,.5),Vector2(.197,.528),Vector2(.232,.542),Vector2(.236,.563),Vector2(.226,.57),Vector2(.197,.565),Vector2(.178,.524),Vector2(.187,.488)],
 ["151211","191411","1c1615","1d1716","241b18","2e201c","41271d","633220","85412a","7e3821","ae5732","843c23","cd7543","ab5530","562f21","261915"])
 c.rod(U*.485,U*.49,.184,Color("ab6a32"),.185,36)
 c.rod(U*.494+R*.061,F*.331+U*.663+R*.31,.014,Color("663716"),.023,14)
 var rng=RandomNumberGenerator.new()
 rng.seed=417
 for i in 55:
  var p=Vector3(rng.randf_range(-.14,.14),.014,rng.randf_range(.11,.388))
  c.egg(p,Vector3(.021,.012,.025),Color("847468").darkened(rng.randf()*.75),6,3)
 for i in [-1,0,1]:
  var start=Vector3(.063*i,.051,.062)
  var end=Vector3(.112*i,.044,.415-.046*i)
  var line=end-start
  var dir=line.normalized()
  c.rod(start,start+line*.6,.039,Color("211916"),.035,10)
  c.rod(start+line*.59,end,.035,Color("59301b"),.033,10)
  c.rod(end,end+dir*.002,.03,Color("be8652"),.03,10)
  for j in 3:
   c.ring(end+dir*.0023,dir.cross(U).normalized(),U,.007+j*.008,.0009,Color("845128"),14)
  for j in 8:
   var v=Vector3(sin(j*.78),cos(j*.78),0)*.034
   c.rod(start+line*rng.randf_range(.48,.74)+v,end+v,.004,Color("331e13"),.002,5)
 var stove=c.flush(parent,BASE)
 var clay=ShaderMaterial.new()
 clay.shader=preload("res://fired_clay.gdshader")
 stove.material_override=clay
 for i in 52:
  var p=Vector3(rng.randf_range(-.125,.125),.027,rng.randf_range(.12,.31))
  p.y+=.047*(1.-smoothstep(.20,.31,p.z))
  c.egg(p,Vector3(.015,.009,.018),Color("af2106").lerp(Color("ff9a24"),rng.randf()),6,3)
 c.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var coals=c.flush(parent,BASE)
 var fire=MeshInstance3D.new()
 parent.add_child(fire)
 fire.position=BASE+U*.049+F*.228
 var quad=QuadMesh.new()
 quad.size=Vector2(.35,.203)
 quad.center_offset=U*.1015
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://wood_fire.gdshader")
 quad.material=mat
 fire.mesh=quad
 coals.reparent(fire,true)
 fire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for side in [-1,1]:
  var layer=MeshInstance3D.new()
  layer.mesh=quad
  layer.position=R*.036*side-F*.093
  layer.rotation.y=side*.84
  layer.scale=Vector3(.76,.95,1.)
  layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  fire.add_child(layer)
 return fire
