extends SceneTree
func _initialize():
 for prefix in ["original_",""]:
  var tea=load("res://"+prefix+"chaya.gd").new()
  print(prefix," ",tea.get_script().resource_path)
  tea.stream=MeshInstance3D.new()
  var c={"liquid":MeshInstance3D.new(),"foam":Node3D.new(),"bubbles":Node3D.new()}
  var start=Time.get_ticks_usec()
  var samples=[]
  for j in 150:
   var before=Time.get_ticks_usec()
   var t=.01+j/150.*1.32
   var amount=150.*(1.-tea.fraction(t))
   var a=tea.tilt_for(0,amount)
   tea.update_liquid(c,0,a,0.,amount,1)
   tea.jet(0,t,Vector3(.091,.046,-.352))
   samples.append(Time.get_ticks_usec()-before)
  samples.sort()
  print("tea 150 frames ",(Time.get_ticks_usec()-start)/1000.," ms p95 ",samples[142]," us")
  for node in c.values():node.free()
  tea.stream.free()
 quit()
