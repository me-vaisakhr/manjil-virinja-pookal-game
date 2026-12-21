extends "res://traffic_brain.gd"
var commuters=[]
func observe(g,player,rider,solo=false):
 super.observe(g,player,rider,solo)
 for c in commuters:add(c.body,c.half,c.vel,0.,false,false,c.model)
