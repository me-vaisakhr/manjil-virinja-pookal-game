extends SceneTree
const Reflection=preload("res://reflection_field.gd")
var failed=0
func _initialize():
 var r=Reflection.new()
 r.points=[Vector3(0,0,12),Vector3(4,0,12),Vector3(9,0,12),Vector3(14,0,12),Vector3(20,0,12)]
 check(r.nearest(Vector2(0,0))==Vector4i(0,1,2,3),"Nearest four probes at road origin")
 check(r.nearest(Vector2(19,0))==Vector4i(4,3,2,1),"Nearest probes change as vehicle moves")
 var atlas=Reflection.texture_map()
 check(atlas!=null,"Reflection atlas loads")
 if atlas:
  var img=atlas.get_image()
  check(img.get_size()==Vector2i(2048,1024),"64 world panoramas with guarded tile edges")
  var clear=0
  var opaque=0
  var pink=0
  for y in range(0,img.get_height(),4):
   for x in range(0,img.get_width(),4):
    var c=img.get_pixel(x,y)
    if c.a<.01:clear+=1
    if c.a>.99:
     opaque+=1
     if c.r-c.g>.051 and c.b-c.g>.051 and c.b>c.r*.62 and c.r>c.b*.62:pink+=1
  check(clear>0 and opaque>0,"Live sky masked separately from static scenery")
  check(pink==0,"No magenta background in opaque atlas pixels")
 quit(failed)
func check(ok:bool,label:String):
 if ok:print("PASS ",label)
 else:
  push_error(label)
  failed+=1
