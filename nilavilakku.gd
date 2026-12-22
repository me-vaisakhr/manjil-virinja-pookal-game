extends RefCounted
# Veranda lamp. The profile follows the outside of the brass casting up
# from the plinth, over the lip, then back into the oil and up the finial.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const BASE=Vector3(-8.28,.35,25.49)
const METAL=[Color("c48c39"),Color("f1c15b"),Color("935729"),Color("ffdb83")]
# Height above the veranda, radius, finish of the band above it.
const PROFILE=[
 [0.,.17,2],[.016,.17,1],[.024,.177,1],[.035,.173,0],[.04,.153,2],
 [.054,.15,0],[.072,.128,0],[.086,.089,1],[.098,.074,2],
 [.107,.073,1],[.115,.094,1],[.125,.095,0],[.134,.068,2],
 [.143,.059,0],[.174,.044,0],[.191,.042,1],[.20,.057,1],[.209,.058,2],
 [.22,.04,0],[.246,.032,0],[.457,.024,0],[.655,.031,1],[.665,.05,1],
 [.675,.05,2],[.683,.04,0],[.712,.066,1],[.734,.07,0],[.758,.062,0],
 [.786,.039,2],[.799,.04,1],[.804,.068,1],[.814,.071,2],
 [.83,.052,0],[.847,.083,0],[.868,.151,0],[.891,.196,1],
 [.904,.21,3],[.915,.209,1],[.918,.2,2],[.903,.19,2],[.88,.136,2],
 [.868,.042,0],[.903,.042,1],[.914,.065,1],[.924,.065,2],
 [.932,.037,0],[.956,.027,1],[.967,.052,1],[.978,.054,2],
 [.986,.043,0],[1.009,.056,1],[1.036,.051,0],[1.065,.032,1],
 [1.103,.013,3],[1.14,.002,0]]
const SIDES=32

static func build(g):
 var b=Craft.new()
 b.material.metallic=.29
 b.material.roughness=.33
 for i in PROFILE.size()-1:
  var a=PROFILE[i]
  var c=PROFILE[i+1]
  var slope=atan2(a[1]-c[1],c[0]-a[0])
  var v=Vector3.RIGHT
  for j in range(1,SIDES+1):
   var w=Vector3.RIGHT.rotated(U,TAU*j/SIDES)
   var k=b.vertices.size()
   b.face(v*a[1]+U*a[0],w*a[1]+U*a[0],w*c[1]+U*c[0],v*c[1]+U*c[0],METAL[a[2]])
   for n in 4:
    b.normals[k+n]=(v if n==0 or n==3 else w)*cos(slope)+U*sin(slope)
   v=w
 b.rod(U*.891,U*.899,.175,Color("66330e"),.182,SIDES)
 var fire=Craft.new()
 fire.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 # Keep the front wick as the contact point for lighting a newspaper.
 var contact=Vector3(.223,.941,0.)
 for j in 5:
  var out=Vector3.RIGHT.rotated(U,TAU*j/5.)
  var rim=U*.921+out*.204
  var tip=U*.941+out*.223
  b.rod(U*.896+out*.127,rim,.007,Color("ead196"),.009,7)
  b.rod(rim,tip,.009,Color("493021"),.005,7)
  var p=tip-contact
  var mid=p+U*.025
  fire.rod(p,mid,.006,Color("ff7622"),.018,8)
  fire.rod(mid,mid+U*(.049+.009*(j%3))+out*.009,.018,Color("ffcf4f"),.001,8)
  fire.egg(p+out*.01+U*.021,Vector3(.011,.019,.011),Color("fff5af"),7,4)
 var lamp=b.flush(g,BASE)
 lamp.name="Nilavilakku"
 lamp.visibility_range_end=34.
 var flames=fire.flush(g,BASE+contact)
 flames.name="Nilavilakku wicks"
 flames.visibility_range_end=35.
 flames.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 flames.hide()
 return flames
