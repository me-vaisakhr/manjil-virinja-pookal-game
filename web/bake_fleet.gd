extends SceneTree

# Run against the original project. Only the temporary web export receives
# these resources. Keep Godot's own packed vertex and index buffers intact.
const Fleet=preload("res://fleet.gd")

func bake(key:String,output:String)->bool:
 var source=Fleet.read_model(key)
 if source.is_empty():return false
 var pack=Resource.new()
 for row in source:
  row[3].surface_set_material(0,null)
 pack.set_meta("parts",source)
 if key.begins_with("far_"):
  pack.set_meta("mask",Fleet.read_mask(key,source[0][3]))
 var dest=output.path_join(key+".res")
 if ResourceSaver.save(pack,dest)!=OK:return false
 var check=ResourceLoader.load(dest,"",ResourceLoader.CACHE_MODE_IGNORE)
 if not check or check.get_meta("mask",PackedByteArray())!=pack.get_meta("mask",PackedByteArray()):return false
 var parts=check.get_meta("parts")
 if parts.size()!=source.size():return false
 for i in parts.size():
  if parts[i].slice(0,3)!=source[i].slice(0,3):return false
  if parts[i][3].get("_surfaces")!=source[i][3].get("_surfaces"):return false
 return true

func _initialize():
 var output=OS.get_cmdline_user_args()[0]
 var count=0
 for key in Fleet.MODELS:
  for name in [key,"far_"+key]:
   if name!=key and not FileAccess.file_exists("res://fleet/"+name+".kv"):continue
   if not bake(name,output):
    push_error("Fleet round-trip failed for "+name)
    quit(1)
    return
   count+=1
   Fleet.cache.clear()
 print("Verified ",count," fleet resources against original render buffers")
 quit()
