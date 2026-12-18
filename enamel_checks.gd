extends RefCounted
const Fleet=preload("res://fleet.gd")
const Enamel=preload("res://enamel.gd")
const Viewer=preload("res://vehicle_view.gd")

static func run(g):
 # Use two actual instances per vehicle. One is always in its original finish.
 var stage=Node3D.new()
 var total=0
 for record in Viewer.RECORDS:
  var key=record[0]
  var art=Fleet.mount(stage,key)
  var stock=Fleet.mount(stage,key)
  var parts=art.get_meta(&"paint_parts")
  var base=stock.get_meta(&"paint_parts")
  if key=="jeep":art.get_node("Wheel0R").reparent(stage,false)
  var channels=Enamel.channels(key)
  var defaults=Enamel.defaults(key)
  var all={}
  var valid=true
  for ch in channels:
   var test=Color("a32b9d")
   all[ch]=test
   Enamel.apply(art,key,{ch:test})
   var changes=0
   for path in parts:
    if parts[path].mesh==base[path].mesh:continue
    var a=parts[path].mesh.surface_get_arrays(0)
    var b=base[path].mesh.surface_get_arrays(0)
    if a[Mesh.ARRAY_COLOR]!=b[Mesh.ARRAY_COLOR]:changes+=1
    if a[Mesh.ARRAY_VERTEX]!=b[Mesh.ARRAY_VERTEX] or a[Mesh.ARRAY_INDEX]!=b[Mesh.ARRAY_INDEX]:valid=false
    if path.get_file() in ["tyre","skin","lens","glass"] or path.begins_with("Driver"):valid=false
   g.check(changes>0 and defaults[ch] is Color,key+" local paint channel "+ch)
   total+=1
  Enamel.apply(art,key,all)
  var first={}
  for path in parts:first[path]=parts[path].mesh
  Enamel.apply(art,key,all)
  for path in parts:
   if parts[path].mesh!=first[path]:valid=false
  all.wear=.82
  Enamel.apply(art,key,all)
  var aged=false
  for path in parts:
   if parts[path].mesh!=first[path] and parts[path].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]!=first[path].surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
    aged=true
    break
  Enamel.apply(art,key,{})
  for path in parts:
   if parts[path].mesh!=base[path].mesh:valid=false
  g.check(valid and aged,key+" reversible wear, geometry, protected surfaces and repeated paint updates")
  if key=="jeep":stage.get_node("Wheel0R").free()
  art.free()
  stock.free()
 stage.free()
 g.check(total==70,"full fleet supports all 70 paint channels")

