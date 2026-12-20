extends "res://original_atlas.gd"

func special_places():
 if zoom>=6. and not transit:place(planar(g.cafe.stall.point),g.cafe.stall.NAME,1)
 super.special_places()
