// Bake with "swift newsprint.swift" from the project directory.
// The HUD and all physical copies share this texture. No runtime font dependencies.
import AppKit
let W=1200, H=840
let b=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:W,pixelsHigh:H,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:b)!
let ink=NSColor(deviceRed:0.13,green:0.12,blue:0.10,alpha:1)
let red=NSColor(deviceRed:0.53,green:0.14,blue:0.08,alpha:1)
let sheet=NSColor(deviceRed:0.93,green:0.90,blue:0.82,alpha:1)
func rect(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ c:NSColor=ink){
 c.setFill()
 NSRect(x:x,y:CGFloat(H)-y-h,width:w,height:h).fill()
}
func line(_ x:CGFloat,_ y:CGFloat,_ u:CGFloat,_ v:CGFloat,_ w:CGFloat=1,_ c:NSColor=ink){
 let p=NSBezierPath()
 p.lineWidth=w
 c.setStroke()
 p.move(to:NSPoint(x:x,y:CGFloat(H)-y))
 p.line(to:NSPoint(x:u,y:CGFloat(H)-v))
 p.stroke()
}
let roman="TimesNewRomanPSMT", bold="TimesNewRomanPS-BoldMT", italic="TimesNewRomanPS-ItalicMT", sans="HelveticaNeue-CondensedBold", ml="MalayalamSangamMN-Bold"
func typeset(_ s:String,_ f:String,_ sz:CGFloat,_ x:CGFloat,_ y:CGFloat,_ width:CGFloat,_ c:NSColor=ink,_ center:Bool=true){
 var size=sz
 var style:[NSAttributedString.Key:Any]=[:]
 var extent=NSSize.zero
 repeat {
  style=[.font:NSFont(name:f,size:size) ?? NSFont.boldSystemFont(ofSize:size),.foregroundColor:c]
  extent=(s as NSString).size(withAttributes:style)
  size-=0.4
 } while extent.width>width && size>8
 (s as NSString).draw(at:NSPoint(x:x+(center ? (width-extent.width)/2 : 0),y:CGFloat(H)-y-extent.height),withAttributes:style)
}
func lines(_ text:[String],_ x:CGFloat,_ y:CGFloat,_ w:CGFloat){
 for (i,l) in text.enumerated(){typeset(l,roman,24,x,y+CGFloat(i)*28,w,ink,false)}
}
rect(0,0,1200,840,sheet)
rect(28,22,1144,3)
typeset("KERALA",sans,31,28,40,225)
typeset("Kottayam District",italic,24,28,77,225)
typeset("കടവ് വാർത്ത",ml,77,260,30,680,red)
typeset("T H E    K A D A V U    D A I L Y",bold,24,260,108,680)
typeset("ONE RUPEE",sans,27,951,43,215)
typeset("Morning edition",italic,24,951,77,215)
for x:CGFloat in [258,942] {rect(x,41,1,78)}
rect(28,141,1144,2)
typeset("VOL. IX    •    NO. 131",bold,18,29,149,221,ink,false)
typeset("KADAVU,    FRIDAY,    JUNE    1,    1984",bold,20,273,147,654)
typeset("പുലർപ്പതിപ്പ്",ml,21,964,143,204)
rect(28,177,1144,4)
rect(28,184,1144,1)
typeset("First rains fill the paddy fields",bold,79,27,192,1146)
typeset("Farmers check the east sluice as water rises along the bund",italic,33,27,278,1146)
rect(28,327,1144,1.5)
rect(343,343,1,431)
rect(851,343,1,431)
typeset("At the sluice",bold,35,29,340,295)
lines(["KADAVU, Thursday.","    At the first sound of rain","on her tiled roof, Leela was","out with her sickle, clearing","grass from the drain.","    By noon the low field had","turned to a sheet of silver.","She lifted the east gate and","watched the water run out.","    “I’ll shut it when there’s","four centimetres left,” she","said. “By morning, we’ll be","planting again.”"],31,395,291)
// Relief print of a country boat, the ghat and coconut trees.
rect(363,348,468,309)
rect(367,352,460,301,sheet)
for i in 0..<26 {
 let y=CGFloat(i)*5+374
 line(377,y,817,y,0.4,ink.withAlphaComponent(0.5))
}
for k in 0..<89 {
 let x=CGFloat(k)*5+378, y=510-abs(sin(CGFloat(k)*0.4))*14
 line(x,y,x,539,5)
}
for k in 0..<64 {
 let x=CGFloat((k*171)%386)+377,y=CGFloat((k*47)%100)+540
 line(x,y,x+CGFloat(k%7)*7+9,y,CGFloat(k%3)+0.5)
}
for k in 0...26 {
 let x=CGFloat(k)
 line(531-x*1.8,457+x,633+x*1.8,457+x,1.4)
}
rect(500,483,166,37,sheet)
for x:CGFloat in [501,533,566,604,641,663]{rect(x,483,5,38)}
rect(563,491,23,29)
func palm(_ x:CGFloat,_ y:CGFloat,_ scale:CGFloat) {
 for i in 0..<34 {
  let t=CGFloat(i)/34
  line(x+30*t*t*scale,y+149*scale*t,x+30*(t+0.035)*(t+0.035)*scale,y+149*scale*(t+0.035),scale*(5+6*t))
 }
 for j in 0..<8 {
  let phi=CGFloat(j)*0.7854, dx=cos(phi)*69*scale, dy=sin(phi)*52*scale
  for k in 0..<26 {
   let a=CGFloat(k)/26, l=x+a*dx, h=y+a*dy-a*(1-a)*86*scale
   line(l,h,l+dx*0.056,h+scale*(1-a)*15,2.9*scale)
  }
 }
}
palm(450,405,0.87)
palm(412,450,0.56)
palm(741,451,0.60)
palm(770,415,0.8)
for i in 0..<200{
 let t=CGFloat(i)/200,x=468+t*260,y=574+88*t*(1-t)
 line(x,y,x,y+sin(t*3.14159)*19,1.8)
}
line(652,518,644,592,19,sheet)
line(652,534,644,592,10)
line(647,553,608,544,5)
line(608,526,622,632,3)
line(651,518,651,531,15)
line(649,557,615,565,5)
line(647,568,645,590,11,sheet)
typeset("A boatman poles past the landing after the rain.",italic,23,363,664,468)
rect(363,707,468,2)
typeset("FRESH FISH AT THE MARKET",sans,24,363,713,468)
typeset("Meena offers four rupees for each catch.",roman,24,362,745,469)
typeset("Across the river",bold,34,872,340,296)
lines(["The school’s letter awaits","collection at the post office","on the east bank. A helper","can take it to the school and","bring back a reply."],874,394,296)
rect(873,552,293,1.5)
typeset("Junction notes",bold,33,871,563,297)
lines(["The red bus on Route 12","calls at the school stop.","    At the junction, Rajan is","serving hot tea to passengers","sheltering from the rain."],874,615,296)
rect(28,787,1144,2)
typeset("Printed and published at the Ferry Road Press, Kadavu, Kottayam District, Kerala.",italic,19,28,796,1144)
// Ink speckle, horizontal fold and soft shadows at the centre crease.
var seed:UInt32=19840601
for y in 0..<H {
 for x in 0..<W {
  let offset=b.bytesPerRow*y+x*4
  seed=seed &* 1664525 &+ 1013904223
  let noise=Int(seed >> 28)-8
  let fold=x-600-Int(1.2*sin(Double(y)*0.012))
  let depth=fold<0 ? -max(0,19+fold) : max(0,10-fold)
  let age=Int(3*sin(Double(x)*0.083+Double(y)*0.001))
  let v=noise+depth+age-Int(max(0,6-abs(y-420)))
  for c in 0..<3 {b.bitmapData![offset+c]=UInt8(clamping:Int(b.bitmapData![offset+c])+v)}
 }
}
try b.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"fleet/newsprint.kv"))
