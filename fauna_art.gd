extends RefCounted
# All artists work in one -Z forward frame with distances scaled by
# withers height. Keep the builder for the player's food props, too.
const Builder=preload("res://craft.gd")
const Cattle=preload("res://bovine_detail.gd")
const Small=preload("res://small_mammals.gd")
var b=Builder.new()

func ball(p,r,c,n=10):
 b.egg(p,r,c,n,6 if n>8 else 4)

func make(parent,kind,origin,size,coat):
 var bovine=kind in ["Cow","Ox","Calf"]
 var root=Node3D.new()
 root.name=kind
 parent.add_child(root)
 root.position=origin
 root.scale=Vector3.ONE*size
 var r={"root":root,"height":size,"coat":coat,"ox":kind=="Ox","cat":kind=="Cat","bovine":bovine,
  "squirrel":kind=="Squirrel","kind":kind,"ears":[],"eyes":[],"tail":[],"legs":[]}
 b.anatomical=true
 if bovine:return Cattle.new().make(b,r)
 return Small.make(r,b)
