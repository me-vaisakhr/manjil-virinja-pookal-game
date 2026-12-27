extends "res://shared_dining.gd"

# All diners share three shapes. Keep a single recently used skin for
# each grip per diner so appearance changes never accumulate resources.
var prepared=[]
var grips={}
func prepare_grips(holder,skin):
 if not prepared.is_empty():return
 var prior=m
 var drink=_drink
 var snack=_long
 m={"root":holder}
 for grip in 3:
  _drink=grip==0
  _long=grip==1
  var hand=super._make_hand(skin)
  prepared.append(hand.mesh.surface_get_arrays(0))
  grips[grip]=[skin,hand.mesh]
  hand.free()
 m=prior
 _drink=drink
 _long=snack

func _make_hand(skin):
 if prepared.is_empty():return super._make_hand(skin)
 var grip=0 if _drink else (1 if _long else 2)
 if not grips.has(grip) or grips[grip][0]!=skin:
  # A glass grip also contains shaded knuckles and nail plates. Rebuild
  # it once for a changed skin colour instead of flattening every colour.
  if _drink:
   var serving=super._make_hand(skin)
   grips[grip]=[skin,serving.mesh]
   return serving
  var a=prepared[grip].duplicate()
  var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
  colors.fill(skin)
  a[Mesh.ARRAY_COLOR]=colors
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  mesh.surface_set_material(0,Craft.new().material)
  grips[grip]=[skin,mesh]
 var hand=MeshInstance3D.new()
 hand.mesh=grips[grip][1]
 m.root.add_child(hand)
 return hand
