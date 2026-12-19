extends RefCounted
# A permutation of the fleet roster gives each working vehicle a stable
# identity without advancing the simulation's random number generator.
const NAMES={
 "Kaveri":"കാവേരി","Thanal":"തണൽ","Malar":"മലർ","Varsha":"വർഷ",
 "Jeevan":"ജീവൻ","Ammini":"അമ്മിണി","Kairali":"കൈരളി","Anugraha":"അനുഗ്രഹ",
 "Aiswarya":"ഐശ്വര്യ","Muthumani":"മുത്തുമണി","Sneha":"സ്നേഹ","Ponmudi":"പൊന്മുടി",
 "Jasmine":"ജാസ്മിൻ","Pulari":"പുലരി","Malabar":"മലബാർ","Madhuram":"മധുരം",
 "Mariya":"മരിയ","Haritha":"ഹരിത","Ganga":"ഗംഗ","Nila":"നിള",
 "Mayura":"മയൂര","Sreedevi":"ശ്രീദേവി","Meenakshi":"മീനാക്ഷി","Mariya Rose":"മരിയ റോസ്",
 "Ponnani":"പൊന്നാനി","Aparna":"അപർണ","Anjali":"അഞ്ജലി","Malarvadi":"മലർവാടി",
 "Nandanam":"നന്ദനം","Devi":"ദേവി","Manimala":"മണിമല","Sakthi":"ശക്തി",
 "Sangeetha":"സംഗീത","Thiruvonam":"തിരുവോണം","Shalom":"ശാലോം","Periyar":"പെരിയാർ",
 "Deepam":"ദീപം","Rohini":"രോഹിണി","Chandrika":"ചന്ദ്രിക","Kalyani":"കല്യാണി",
 "Aluva Star":"ആലുവ സ്റ്റാർ","Vasantham":"വസന്തം","Pavithra":"പവിത്ര","Amala":"അമല",
 "Neelima":"നീലിമ","Tharangam":"തരംഗം","Prabha":"പ്രഭ","Sagar":"സാഗർ",
 "Supriya":"സുപ്രിയ","Anitha":"അനിത","Poonila":"പൂനില","Asha":"ആശ",
 "Sajini":"സജിനി","Anaswara":"അനശ്വര","Sreehari":"ശ്രീഹരി","Swapna":"സ്വപ്ന",
 "Fathima":"ഫാത്തിമ","Bharathi":"ഭാരതി","Daya":"ദയ","Mullappoo":"മുല്ലപ്പൂ",
 "Chembakam":"ചെമ്പകം","Ambady":"അമ്പാടി","Surya":"സൂര്യ","Kannan":"കണ്ണൻ"}
const COLOURS=["6e1b14","174338","263c59","69243a","23525a","483423"]
const Craft=preload("res://craft.gd")

static func assign(c,number):
 if c.kind not in ["lorry","matador","auto"]:return
 var id=(number*23+9)%NAMES.size()
 c.vehicle_name=NAMES.keys()[id]
 c.label=c.vehicle_name+" · "+c.label
 mount(c.art,c.model,c.vehicle_name)

static func mount(art,key,title):
 var colour=Color(COLOURS[posmod(hash(title),COLOURS.size())])
 var b=Craft.new()
 match key:
  "goods":_panel(b,art,title,colour,Vector3(0,2.266,2.583),2.09,.323,.165)
  "classic":_panel(b,art,title,colour,Vector3(0,2.141,2.332),1.70,.288)
  "lorry":_panel(b,art,title,colour,Vector3(.15,2.12,2.325),1.32,.254,.065)
  "matador":_panel(b,art,title,colour,Vector3(0,1.452,2.09),1.26,.158)
  "auto","pinkauto":_panel(b,art,title,colour,Vector3(0,1.028,-1.179),.73,.104)
  _:return
 if key in ["goods","lorry","classic"]:
  _panel(b,art,title,colour,Vector3(0,1.147,-2.623),1.29,.174)
 var panel=b.flush(art)
 panel.name="Nameboards"
 panel.visibility_range_end=55.
 panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _panel(b,art,title,colour,center,width,height,arch=0.):
 var side=signf(center.z)
 var edge=Color("e8b659")
 var at=center
 var pieces=16 if arch else 1
 for j in pieces:
  var x0=width*(float(j)/pieces-.5)
  var x1=x0+width/pieces
  var a=at+Vector3(x0,arch*(1.-pow((x0+at.x)/1.1,2.)),0)
  var d=at+Vector3(x1,arch*(1.-pow((x1+at.x)/1.1,2.)),0)
  var h=Vector3.UP*height*.5
  b.face(a-h,d-h,d+h,a+h,colour)
  for s in [-1.,1.]:
   var line=h*s*.94+Vector3.BACK*side*.002
   b.face(a+line,d+line,d+line-h*s*.066,a+line-h*s*.066,edge)
 var text=Label3D.new()
 text.name="CabName" if side>0 else "RearName"
 text.font_size=64
 text.font=preload("res://fonts/board.tres")
 text.text=NAMES[title]
 text.language="ml"
 text.modulate=Color("ffe6a2")
 text.outline_modulate=Color("24120b")
 text.outline_size=4
 text.double_sided=false
 text.shaded=true
 text.visibility_range_end=55.
 text.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var measure=text.font.get_string_size(text.text,HORIZONTAL_ALIGNMENT_LEFT,-1,text.font_size)
 text.pixel_size=minf(height*.95/measure.y,width*.89/measure.x)
 text.rotation.y=0. if side>0 else PI
 text.position=at+Vector3(0,arch*.83,side*.011)
 art.add_child(text)
