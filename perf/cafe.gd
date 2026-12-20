extends "res://original_cafe.gd"

func setup(g):
 super.setup(g)
 if not (g.distance_lod.phone or g.distance_lod.safe):return
 # The village loader is still showing. Prime the existing shared geometry
 # cache in an unattached holder without placing or purchasing any food.
 var holder=Node3D.new()
 diner.prepare_grips(holder,g.hero.profile.skin)
 visitor.prepared=diner.prepared
 food.make(holder,"chaya").free()
 for item in Food.PORTIONS:
  food.make(holder,item).free()
  food.bite(holder,item).free()
 holder.free()
