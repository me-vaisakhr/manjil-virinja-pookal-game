# Exercises the native scene or the streamed pack with --stream-terrain --phone.
extends SceneTree
const Beds=preload("res://paddy_beds.gd")
var failures=0

func check(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  printerr("FAIL ",label)

func texture_check(mat,key,side,format):
 var tex=mat.get_shader_parameter(key)
 var img=tex.get_image() if tex else null
 check(img and img.get_size()==Vector2i(side,side) and img.get_format()==format and img.get_mipmap_count()==roundi(log(side)/log(2.)),key+" has a complete linear mip chain")
 return img

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 var mat=g.ground_shader
 var gravel=texture_check(mat,"gravel",256,Image.FORMAT_RGBA8)
 texture_check(mat,"thatch",256,Image.FORMAT_L8)
 var cuts=texture_check(mat,"road_wear",512,Image.FORMAT_RGBA8)
 var profile=texture_check(mat,"gravel_depth",256,Image.FORMAT_RG8)
 if cuts:
  var crevices=0
  var intact=0
  var rims=0
  for y in range(0,512,2):
   for x in range(0,512,2):
    var tex=cuts.get_pixel(x,y)
    if tex.g>.45 and tex.r<.5:crevices+=1
    if tex.g==0. and tex.r==1.:intact+=1
    if Vector2(tex.b-.5,tex.a-.5).length()>.1:rims+=1
  check(crevices>500 and intact>54000 and rims>1500,"Crack depth follows the dark cuts with sloping edges and intact asphalt")
 if profile and gravel:
  var chips=0
  var volume=0.
  var soil=0.
  var shadows=0
  for y in profile.get_height():
   for x in profile.get_width():
    var h=profile.get_pixel(x,y)
    if gravel.get_pixel(x,y).a<.7:
     volume+=h.r
     chips+=1
    else:soil+=h.r
    if h.g<.8:shadows+=1
  check(chips>0 and chips<65536 and volume/chips>soil/(65536-chips)+.13,"Pebble height agrees with the original stone mask")
  check(shadows>1000 and shadows<14000,"Local occlusion leaves exposed ground light")
 if gravel:
  var count=gravel.get_width()*gravel.get_height()
  var tilt=Vector2.ZERO
  var energy=0.
  var pebbles=0
  var earth=0
  for y in gravel.get_height():
   for x in gravel.get_width():
    var c=gravel.get_pixel(x,y)
    var gradient=Vector2(c.r,c.g)*2.-Vector2.ONE
    tilt+=gradient
    energy+=gradient.length_squared()
    if c.a<.7:pebbles+=1
    if c.a>.9:earth+=1
  check(tilt.length()/count<.025 and energy/count>.03,"Gravel normals have relief without a directional tilt")
  check(pebbles>.1*count and earth>.35*count,"Smoother stones and rougher earth both present")
 var banks=0
 for child in g.get_children():
  if child is MeshInstance3D and child.material_override==g.bund_shader:banks+=1
 check(banks==Beds.VILLAGE_BEDS.size()+Beds.BEDS.size(),"All paddy banks share one material")
 for surface in [g.river_life.bed,g.bund_shader]:
  check(surface.get_shader_parameter("gravel_depth")==mat.get_shader_parameter("gravel_depth"),surface.shader.resource_path+" shares depth allocation")
  check(surface.get_shader_parameter("gravel")==mat.get_shader_parameter("gravel"),surface.shader.resource_path+" shares gravel allocation")
 var routes=mat.get_shader_parameter("routes").get_image()
 var aligned=true
 for i in range(0,4096,13):
  var t=i*.5-1024.
  var sample=routes.get_pixel(i,1)
  var expected=Color(g.road(t),g.path_z(t),g.bank_at(t,true),g.bank_at(t,false))
  if not sample.is_equal_approx(expected):aligned=false
 check(aligned,"Road and bank lookup follows the actual survey")
 check(mat.get_shader_parameter("paths")!=null and mat.get_shader_parameter("hollows")!=null,"Existing path and depression maps bound")
 # Storm and subsequent clear spell in the long weather cycle.
 g.day=3
 g.mins=550.
 g.update_sky()
 g.update_life(.016)
 check(g.raining and mat.get_shader_parameter("storm")>0.,"Ground receives live rain")
 g.monsoon.fill=.72
 g.monsoon.tick(g,.016)
 check(is_equal_approx(mat.get_shader_parameter("standing_water"),g.monsoon.fill),"Road follows accumulated water")
 var hit=Vector3(1.,0.,5.)
 var key=g.monsoon.EVENTS[g.monsoon.rings%4]
 g.monsoon.ring(g,hit,false)
 check(mat.get_shader_parameter(key)==Vector3(hit.x,hit.z,g.water_clock),"Footfall ripples reach the material")
 # Quality changes mid-storm should never reset wetness or double the
 # pass. Reuse the terrain maps instead of allocating them per shower.
 var weather=g.monsoon
 weather.collect(1.,2.)
 g.set_relief_mode(2)
 weather.tick(g,.016)
 var pools=mat.next_pass
 check(pools!=null and pools==weather.reflections,"Wet roads attach the reflection pass")
 if pools:
  for k in ["routes","gravel","hollows"]:
   check(mat.get_shader_parameter(k)==pools.get_shader_parameter(k),"Reflection reuses "+k)
  check(is_equal_approx(mat.get_shader_parameter("road_film"),weather.film),"Film reaches the asphalt independently")
  key=weather.EVENTS[weather.rings%4]
  weather.ring(g,hit,false)
  check(pools.get_shader_parameter(key)==mat.get_shader_parameter(key),"One ripple disturbs both surface passes")
  g.set_relief_mode(0)
  weather.tick(g,.016)
  check(mat.next_pass==null and mat.get_shader_parameter("standing_water")>.5,"Low tier preserves the puddles without a reflection pass")
  g.set_relief_mode(1)
  weather.tick(g,.016)
  check(mat.next_pass==pools and pools.get_shader_parameter("water_detail")==1,"Balanced reuses the reflection pass after switching")
  g.mins=725.
  g.update_sky()
  weather.collect(0.,160.)
  weather.tick(g,.016)
  check(mat.next_pass==null and mat.get_shader_parameter("road_film")==0. and g.monsoon.eaves.placed==0,"Dry surfaces retire the reflection pass and roof streams")
 print("Terrain failures ",failures)
 quit(int(failures!=0))
