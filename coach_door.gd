extends RefCounted

static func entry(art):
 return -4.19 if art.get_meta(&"fleet_key","bus")=="bus" else 1.05

static func pose(art,amount):
 var panel=art.get_node("BusDoor")
 var t=smoothstep(0.,1.,amount)
 # Waist gates fold back against the body, leaving the fixed high rails clear.
 panel.rotation.y=-PI*t
