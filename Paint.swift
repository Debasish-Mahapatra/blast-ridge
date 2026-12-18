import Cocoa
let bg=0x161426, panelColor=0x201e38, edge=0x403c5e, white=0xfff7e9, gold=0xffc144, muted=0xaaa6c7
let teams=[0x42edff,0xff705b,0xb3ea43,0xffce49,0xc997ff,0xff8ecb,0x64f7ae,0x94acff]
var colors=[Int:NSColor](),assets=[String:NSImage]()
func color(_ n:Int,_ alpha:Double=1)->NSColor {
    if colors[n]==nil {colors[n]=NSColor(srgbRed:Double(n>>16)/255,green:Double((n>>8)&255)/255,blue:Double(n&255)/255,alpha:1)}
    return alpha==1 ? colors[n]! : colors[n]!.withAlphaComponent(alpha)
}
func box(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ n:Int,_ a:Double=1){
    color(n,a).setFill();NSRect(x:x,y:y,width:w,height:h).fill()
}
func block(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ n:Int,_ cut:Double=4){
    box(x+cut,y,w-cut*2,h,n);box(x,y+cut,w,h-2*cut,n)
}
func dot(_ x:Double,_ y:Double,_ radius:Double,_ n:Int,_ a:Double=1) {
    color(n,a).setFill();NSBezierPath(ovalIn:NSRect(x:x-radius,y:y-radius,width:radius*2,height:radius*2)).fill()
}
func image(_ file:String,_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ a:Double=1) {
    if assets[file]==nil {assets[file]=NSImage(contentsOf:Bundle.main.url(forResource:file,withExtension:"png")!)!}
    assets[file]!.draw(in:NSRect(x:x,y:y,width:w,height:h),from:.zero,operation:.sourceOver,fraction:a,respectFlipped:true,hints:[.interpolation:NSImageInterpolation.none.rawValue])
}
func label(_ str:String,_ x:Double,_ y:Double,_ size:Double,_ n:Int=white,_ align:Double=0.5,_ weight:NSFont.Weight = .bold,_ spacing:Double=0) {
    let attr:[NSAttributedString.Key:Any]=[.font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:color(n),.kern:spacing]
    let s=str as NSString,sz=s.size(withAttributes:attr)
    s.draw(at:NSPoint(x:round(x-sz.width*align),y:round(y-sz.height*0.5)),withAttributes:attr)
}
// Hand-lettered 5 by 7 display face
let glyphs:[Character:[Int]]=[
"A":[14,27,27,31,27,27,27],"B":[30,27,27,30,27,27,30],"C":[15,24,24,24,24,24,15],
"D":[30,27,27,27,27,27,30],"E":[31,24,24,30,24,24,31],"F":[31,24,24,30,24,24,24],
"G":[15,24,24,27,27,27,15],"H":[27,27,27,31,27,27,27],"I":[15,6,6,6,6,6,15],
"J":[7,3,3,3,3,27,14],"K":[27,27,30,28,30,27,27],"L":[24,24,24,24,24,24,31],
"M":[17,27,31,31,27,27,27],"N":[19,27,31,31,27,27,25],"O":[14,27,27,27,27,27,14],
"P":[30,27,27,30,24,24,24],"Q":[14,27,27,27,27,30,15],"R":[30,27,27,30,28,30,27],
"S":[15,24,24,14,3,3,30],"T":[31,31,6,6,6,6,6],"U":[27,27,27,27,27,27,14],
"V":[27,27,27,27,27,14,4],"W":[27,27,27,31,31,27,17],"X":[27,27,14,4,14,27,27],
"Y":[27,27,27,14,6,6,6],"Z":[31,3,6,12,24,24,31],
"0":[14,27,27,27,27,27,14],"1":[6,14,6,6,6,6,15],"2":[30,3,3,14,24,24,31],
"3":[30,3,3,14,3,3,30],"4":[27,27,27,31,3,3,3],"5":[31,24,24,30,3,3,30],
"6":[14,24,24,30,27,27,14],"7":[31,3,3,6,6,12,12],"8":[14,27,27,14,27,27,14],
"9":[14,27,27,15,3,3,14],"-":[0,0,0,31,0,0,0],"+":[0,4,4,31,4,4,0],
"/":[1,3,2,6,12,8,24],"°":[6,9,6,0,0,0,0],"!":[6,6,6,6,6,0,6]]
var letterPaths=[Character:NSBezierPath]()
func pixel(_ str:String,_ x:Double,_ y:Double,_ p:Double,_ n:Int,_ align:Double=0.5,_ wide:Double=1) {
    let g=NSGraphicsContext.current!.cgContext
    g.saveGState();g.setShouldAntialias(false)
    g.translateBy(x:round(x-Double(str.count*6-1)*p*wide*align),y:round(y-3.5*p));g.scaleBy(x:p*wide,y:p)
    color(n).setFill()
    for ch in str {
        if let rows=glyphs[ch],letterPaths[ch]==nil {
            let path=NSBezierPath()
            for (j,v) in rows.enumerated(){for i in 0..<5 where (v & (16>>i)) != 0 {
                path.appendRect(NSRect(x:i,y:j,width:1,height:1))
            }}
            letterPaths[ch]=path
        }
        letterPaths[ch]?.fill();g.translateBy(x:6,y:0)
    }
    g.restoreGState()
}
func chevron(_ x:Double,_ y:Double,_ right:Bool,_ n:Int,_ p:Double=3){
    for i in -3...3 {box(x+Double(1-abs(i))*(right ? p : -p),y+Double(i)*p-p/2,2*p,p,n)}
}
func raster(_ w:Int,_ h:Int,_ paint:()->Void)->NSImage {
    let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:w,pixelsHigh:h,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    let ctx=NSGraphicsContext(bitmapImageRep:rep)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current=NSGraphicsContext(cgContext:ctx.cgContext,flipped:true)
    ctx.cgContext.translateBy(x:0,y:Double(h));ctx.cgContext.scaleBy(x:1,y:-1);ctx.cgContext.setShouldAntialias(false)
    paint()
    NSGraphicsContext.restoreGraphicsState()
    let img=NSImage(size:CGSize(width:w,height:h));img.addRepresentation(rep);return img
}
func terrain(_ game:Match)->NSImage {
    raster(640,320) {
        var seed=13277
        func rand(_ max:Int)->Int {seed=(seed*16807)%2147483647;return seed%max}
        let map=game.settings.map
        let palette=[
        [0xffde78,0xf89546,0xca523a,0x8b3845,0x582942,0x3d213b,0x2d1b35],
        [0xf5fcff,0x9aeafa,0x428fc9,0x36528c,0x2b3467,0x22264f,0x1c1c3c],
        [0xe2ff79,0x8bd54a,0x40974e,0x305544,0x674037,0x4c2d3c,0x322339],
        [0xffa3f2,0xe146bd,0x674bbe,0x362374,0x2a205d,0x181946,0x0e102c],
        [0xffec64,0xff7624,0xc93419,0x732539,0x471c34,0x30162c,0x22142b],
        [0xffea95,0xe99b51,0x9f5e35,0x693b37,0x4b3436,0x343042,0x29223c]][map]
        if game.ocean {
            for j in 0..<640 {
                let y=round(game.ground[j]/2)
                if y>=258 {continue}
                for k in 0..<6 where y+Double(k*3)<258 {
                    let top=y+Double(k*3)
                    box(Double(j),top,1,258-top,palette[k])
                }
                box(Double(j),258,1,2,0x8cffff)
            }
            return
        }
        for j in 0..<640 {
            let x=Double(j),y=round(game.ground[j]/2)
            let fresh=game.ground[j]==game.original[j]
            let wave=sin(x*0.08)+sin(x*0.163)*0.6+sin(x*0.47)*0.3
            let offsets=[0,2,5+wave,9+wave*2,13+wave*2,19+wave*3,31+wave*5]
            for k in 0...6 {
                let v=round(offsets[k])+Double(k<2 ? 0:rand(k+1))
                box(x,y+v,1,320-y-v,palette[fresh ? k:min(k+2,6)])
            }
            if rand(5)==0 {box(x,y+4+Double(rand(11)),1,Double(rand(6)+1),palette[2+rand(3)])}
            for _ in 0..<3 {
                let v=Double(rand(90)+20)
                if j%3==0 {box(x,y+v,Double(rand(4)+1),Double(rand(2)+1),palette[4+rand(3)])}
            }
        }
        for j in 0..<640 {
            let x=Double(j),y=round(game.ground[j]/2)
            if game.ground[j] != game.original[j] || game.tanks.indices.contains(where:{game.visible($0) && abs(game.tanks[$0].x-Double(j*2))<52}) {continue}
            if rand(12)==1 {
                for i in -3...3 {
                    let h=Double(1+rand(5))
                    box(x+Double(i),y-h,1,h,palette[rand(3)])
                }
            }
            if rand(32)==1 {
                let w=Double(rand(6)+4)
                block(x-w/2,y-w*0.6,w,w*0.78,palette[3],1)
                box(x-w/2+1,y-w*0.6,w-2,1,palette[1])
            }
            if [23,58,155,212,462,501,610].contains(j) {
                let h=Double(15+rand(19))
                if map==1 || map==2 {
                    for i in 0..<3{
                        for k in 0..<12{
                            let w=Double(k/2+1+i),v=y-26+Double(i*7+k)
                            box(x-w,v,w*2,1,k<4 ? palette[1]:palette[5])
                        }
                    }
                } else if map==0 {
                    let a=0x402041,b=0x853849
                    block(x-3,y-h,7,h+1,a,1);box(x-1,y-h+1,2,h-2,b)
                    for s in [-1.0,1] {
                        let v=y-h*0.46+s*3,l=x+s*8
                        block(l-2,v-h/3,5,h/3+2,a,1)
                        box(min(l,x),v-2,9,4,a);box(l-1,v-h/3+1,1,h/3,b)
                    }
                }
            }
        }
    }
}
