import AppKit
var texts=[String:[[Int]]]()
for (k,word,font,sz) in [
 ("ks","K S R T C","HelveticaNeue-CondensedBold",54),("busno","T 712","HelveticaNeue-Bold",36),
 ("kerala","കേരളം","MalayalamSangamMN-Bold",42),("krs","Kerala Roadways","Georgia-Bold",52),("round","KRS","Georgia-Bold",36),
 ("goods","M A L A B A R","Georgia-Bold",51),("tata","TATA","HelveticaNeue-CondensedBlack",48),("reg1","KLD","HelveticaNeue-Bold",38),("reg2","7143","HelveticaNeue-Bold",38),
 ("van","MATADOR","HelveticaNeue-Bold",46),("series","F307","HelveticaNeue-Bold",46),
 ("route","കടവ്","MalayalamSangamMN-Bold",60),("line","കോട്ടയം","MalayalamSangamMN-Bold",47),
 ("truck","MALABAR","Rockwell-Bold",48),("taxi","TAXI","HelveticaNeue-Bold",38),("bus","LEYLAND","HelveticaNeue-Bold",38),
 ("service","KADAVU   MOTORS","HelveticaNeue-CondensedBold",37),("rear","SOUND    HORN","Rockwell-Bold",36),
 ("lorry","GOODS  CARRIER","HelveticaNeue-Bold",36),("stop","STOP","HelveticaNeue-Bold",34),
 ("12","12","HelveticaNeue-CondensedBold",44),("mark","Ambassador","TimesNewRomanPS-BoldItalicMT",41),("padmini","Premier","TimesNewRomanPS-BoldItalicMT",41),
 ("legacy","മലബാർ","MalayalamSangamMN-Bold",46)
]{
 let w=540,h=138
 let b=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:w,pixelsHigh:h,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
 let ctx=NSGraphicsContext(bitmapImageRep:b)!
 NSGraphicsContext.current=ctx
 NSColor.black.setFill();NSRect(x:0,y:0,width:w,height:h).fill()
 let f=NSFont(name:font,size:CGFloat(sz)) ?? NSFont.boldSystemFont(ofSize:CGFloat(sz))
 (word as NSString).draw(at:NSPoint(x:12,y:18),withAttributes:[.font:f,.foregroundColor:NSColor.white])
 var spans=[[Int]]()
 for y in 0..<h{
 var first = -1
 for x in 0..<w{
 let lit = (x < w-1 && b.bitmapData![b.bytesPerRow*y+x*4]>110)
 if lit && first<0 {first=x}
 if !lit && first>=0 {spans.append([first,x,y]);first = -1}
 }
 }
 print(k,spans.count)
 texts[k]=spans
}
try JSONSerialization.data(withJSONObject:texts).write(to:URL(fileURLWithPath:"markings.json"))
