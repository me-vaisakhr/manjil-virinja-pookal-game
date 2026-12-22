extends RefCounted
# Rows follow increasing Z. District centres retain their original names.
const BUS_LINE="Kallumala – Vettukad"
const NAMES=[
 ["Kallumala","Kurinjimedu","Malakkadavu","Mukkavala","Nellikkunnu"],
 ["Chembakam","Kottappadi","Vadakkekara","Panangad","Mannur"],
 ["Poomala","Puthenchantha","Kadavu","Aalinchuvadu","Kurisumukku"],
 ["Kayalpuram","Thengumuri","Vallakkadavu","Vettukad","Pulluvazhi"],
 ["Cheruvallur","Elamkulam","Thekkekara","Kanjiraveli","Mavinchodu"]]
const MALAYALAM=[
 ["കല്ലുമല","കുറിഞ്ഞിമേട്","മലക്കടവ്","മുക്കവല","നെല്ലിക്കുന്ന്"],
 ["ചെമ്പകം","കോട്ടപ്പടി","വടക്കേക്കര","പനങ്ങാട്","മണ്ണൂർ"],
 ["പൂമല","പുത്തൻചന്ത","കടവ്","ആലിൻചുവട്","കുരിശുമുക്ക്"],
 ["കായൽപുരം","തെങ്ങുമുറി","വള്ളക്കടവ്","വെട്ടുകാട്","പുല്ലുവഴി"],
 ["ചെറുവല്ലൂർ","ഏലംകുളം","തെക്കേക്കര","കാഞ്ഞിരവേലി","മാവിൻചോട്"]]
static var centres:Dictionary={}
static func name_at(col:int,row:int)->String:
 return NAMES[row][col]
static func build(g):
 if not centres.is_empty():return
 for row in 5:
  for col in 5:
   centres[name_at(col,row)]=g.junction(col,row)
static func nearest(g,p:Vector2)->String:
 build(g)
 var best=INF
 var name="Kadavu"
 for n in centres:
  var d=p.distance_squared_to(centres[n])
  if d<best:
   best=d
   name=n
 return name
