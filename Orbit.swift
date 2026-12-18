import Cocoa

struct Camera {
    var u:Double,focus:Point,right:Point,cx:Double,cy:Double,scale:Double,lift:Double,depth:Double
    init(_ g:Match) {
        let t=g.phase == .rotating ? clamp(1-g.delay/g.rotationDuration,0.0,1.0):0
        u=t*t*(3-2*t)
        let yaw=g.yaw
        let end=atan2(g.axis.y,g.axis.x),delta=atan2(sin(end-yaw),cos(end-yaw))
        let progress=min(1,t*1.35)
        let a=yaw+delta*progress*progress*(3-2*progress)
        right=Point(cos(a),sin(a));focus=g.center*u
        cx=417+223*u;cy=446+29*u;scale=0.535+0.465*u
        lift=cos(0.90*(1-u));depth=sin(0.90*(1-u))
    }
    func project(_ p:Point,_ height:Double)->Point {
        let d=p-focus
        return Point(cx+scale*d.dot(right),cy+scale*(d.dot(right.normal)*depth+(height-475)*lift))
    }
}
private let palettes=[
    [0xffd07d,0xf69148,0xda5f3e,0xa3424e,0x733550,0x53294c],
    [0xfafdff,0xace6ff,0x76beda,0x5991cc,0x4969a6,0x3e477d],
    [0xe4f087,0xa9d752,0x73b949,0x419c55,0x277b55,0x156052],
    [0xff80d7,0xba62cf,0x8454bc,0x614899,0x473775,0x363267],
    [0xffb13b,0xf06923,0xad3932,0x72243a,0x462136,0x281a30],
    [0xffdd8c,0xf1af5b,0xc47f4f,0x4acedd,0x268fc9,0x145caa]
]
private func shaded(_ col:Int,_ amount:Int)->UInt32 {
    let r=clamp(((col>>16)*amount)>>8,0,255)
    let g=clamp((((col>>8)&255)*amount)>>8,0,255)
    let b=clamp(((col&255)*amount)>>8,0,255)
    return UInt32(r|(g<<8)|(b<<16)) | 0xff000000
}
// Orthographic heightfield renderer. Sweep away from the camera, keeping the silhouette
// of each screen column. The final view cuts through both vehicles' world positions.
func relief(_ game:Match,_ camera:Camera)->NSImage {
    let w=640,h=400
    let bmp=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:w,pixelsHigh:h,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:w*4,bitsPerPixel:32)!
    let ptr=UnsafeMutableRawPointer(bmp.bitmapData!).assumingMemoryBound(to:UInt32.self)
    ptr.initialize(repeating:0,count:w*h)
    let g=game.arena,pal=palettes[game.settings.map],ocean=game.ocean
    let c=camera,u=c.u,dir=c.right.normal
    let radius=627+182*u*u
    let dz=3.0
    let ds=dir*dz
    let cut=min(radius,radius*(1-u)*1.55)
    for sx in 0..<w {
        let d=(Double(sx*2)-c.cx)/c.scale
        let start=c.focus+c.right*d
        let disc=radius*radius-start.dot(start)+pow(start.dot(dir),2)
        if disc<=0 {continue}
        let mid = -start.dot(dir)
        var z=min(cut,mid+sqrt(disc)),p=start+dir*z
        let finish=max(-cut,mid-sqrt(disc))
        var last=h
        var first=true
        while z>=finish {
            let x=Int(256.5+p.x/4),y=Int(256.5+p.y/4)
            if x>0 && x<512 && y>0 && y<512 {
                let k=y*513+x,v=g.heights[k]
                let sy=clamp(Int((c.cy+c.scale*(z*c.depth+(v-475)*c.lift))*0.5),0,h-1)
                if first {
                    last=min(h,sy+Int(17+u*112))
                    for j in sy..<last {
                        let band=(j-sy)/4
                        ptr[j*w+sx]=shaded(pal[min(5,band+2)],ocean ? 151:168)
                    }
                    last=min(h,sy+2);first=false
                }
                if sy<last {
                    let change=g.heights[k+1]-g.heights[k-1]+g.heights[k+513]-g.heights[k-513]
                    let noise=((x*1771 ^ y*537 ^ (x*y))&15)-7
                    let col:UInt32
                    if ocean && v>=515.95 {
                        let q=sin(p.y/7+sin(p.x/57)*2)+sin(p.x/28+p.y/14+cos(p.y/47)*3)
                        let idx=q>1.77 ? 3:(q > -0.38 ? 4:5)
                        col=shaded(pal[idx],246+noise)
                    } else {
                        let band=clamp(Int((v-386)/32),0,ocean ? 2:5)
                        let line=Int(v)%16<2 ? -22:0
                        let lit=clamp(247+Int(change*4)+noise+line,115,324)
                        col=shaded(pal[band],lit)
                    }
                    for j in sy..<last {ptr[j*w+sx]=col}
                    last=sy
                }
            }
            z-=dz;p=p-ds
        }
    }
    let out=NSImage(size:CGSize(width:w,height:h));out.addRepresentation(bmp);return out
}

extension GameView {
    func orbit(){
        let g=game,c=Camera(g),choose=g.phase == .choosing,bot=g.settings.bots[g.active]
        let ctx=NSGraphicsContext.current!.cgContext
        if choose {
            box(0,0,1280,800,bg)
            image(scenes[g.settings.map],0,0,1280,800)
            box(0,0,1280,800,0x100f25,0.82)
            for i in 0..<22 {box(Double(i*40),96,1,640,white,0.055)}
            for j in 0..<16 {box(0,Double(96+j*40),826,1,white,0.055)}
        } else {
            world()
            box(0,0,1280,800,bg,0.86*(1-c.u))
        }
        if choose && (cachedRevision != g.arena.revision || cachedYaw != g.yaw) {
            cachedYaw=g.yaw
            overview=relief(g,c);cachedRevision=g.arena.revision
        }
        let scene=choose ? overview:relief(g,c)
        let fade=min(1,4*(1-c.u))
        scene?.draw(in:CGRect(x:0,y:0,width:1280,height:800),from:.zero,operation:.sourceOver,fraction:fade,respectFlipped:true,hints:[.interpolation:NSImageInterpolation.none.rawValue])
        let points=g.tanks.map{c.project($0.place,g.arena.height($0.place))}
        let hovered=Int(hover.dropFirst(6)) ?? -1
        let marked=choose ? (hover.hasPrefix("target") ? hovered:-1):g.target
        if g.tanks.indices.contains(marked) && marked != g.active {
            let from=points[g.active],to=points[marked],length=(to-from).length
            for k in stride(from:0.0,to:length,by:14) {
                let at=from+(to-from)*(k/length)
                box(at.x-3,at.y-3,6,6,bg,fade);box(at.x-2,at.y-2,4,4,white,fade)
            }
        }
        if choose && !bot {area(24,169,785,565,"orbit")}
        ctx.saveGState()
        for i in g.tanks.indices.sorted(by:{points[$0].y<points[$1].y}) {
            let pos=points[i],x=pos.x,y=pos.y,n=teams[i],me=i==g.active
            let actor=g.visible(i)
            let alpha=choose || actor ? 1:clamp((0.56-c.u)*4,0,1)
            if alpha==0 {continue}
            ctx.setAlpha(alpha)
            let focus=me || i==marked
            if focus && fade>0.34 {
                let ring=NSBezierPath(ovalIn:CGRect(x:x-51,y:y-17,width:102,height:34))
                color(n).setStroke();ring.lineWidth=3;ring.stroke()
            }
            box(x-30,y-3,60,7,bg,0.6)
            let factor=0.72+0.28*c.u
            tank(i,x,y-27*factor,me ? g.current.angle:27,factor,0,choose ? x>c.cx : x>points[g.active].x)
            if choose {
                block(x-22,y-71,44,30,focus ? n:bg)
                label("P"+String(i+1),x,y-56,16,focus ? bg:n,0.5,.heavy)
                if !me && !bot {area(x-45,y-76,90,90,"target"+String(i))}
            }
        }
        ctx.restoreGState()
        if !choose {
            hud();console()
            return
        }
        box(0,0,1280,97,panelColor)
        pixel("BLAST",100,47,4,white);pixel("RIDGE",230,47,4,gold)
        label(maps[g.settings.map],418,48,20,muted)
        label("ROUND  "+String(g.round)+" / 8",705,48,18,white,0.5,.heavy,1)
        button(1125,25,122,52,"Pause","pause")
        box(829,97,451,703,bg)
        box(829,97,3,703,edge)
        block(852,119,404,88,panelColor)
        let active=g.active
        let n=teams[active]
        block(867,135,60,54,n)
        label("P"+String(active+1),897,162,20,bg,0.5,.heavy)
        label(g.name(active),944,147,20,n,0,.heavy)
        label(bot ? "Choosing a target…":"Your turn",944,177,16,white,0,.semibold)
        label(String(g.current.score)+" pts",1238,176,16,muted,1)
        label("OPPONENT",865,237,14,muted,0,.heavy,1.2)
        label("RANGE",1126,237,14,muted,0.5,.heavy,1)
        label("PTS",1220,237,14,muted,0.5,.heavy,1)
        var row=0
        for i in g.tanks.indices where i != active {
            let y=259+Double(row*71),id="target"+String(i),sel=id==hover
            block(852,y,404,61,sel ? edge:panelColor)
            block(866,y+10,45,41,teams[i])
            label("P"+String(i+1),889,y+30,16,bg,0.5,.heavy)
            let str=g.name(i)
            let width=(str as NSString).size(withAttributes:[.font:NSFont.systemFont(ofSize:17,weight:.bold)]).width
            label(str,922,y+30,min(17,17*154/max(1,width)),white,0,.bold)
            label(String(Int(g.range(i).rounded())),1126,y+30,17,muted)
            label(String(g.tanks[i].score),1220,y+30,18,sel ? gold:white)
            if !bot {area(852,y,404,61,id)}
            row+=1
        }
        block(238,105,351,49,bg)
        pixel(bot ? "CPU TURN":"CHOOSE A TARGET",413,129,3,gold)
        if !bot {
            button(26,113,127,46,"↶   Left","orbitL")
            button(675,113,127,46,"Right   ↷","orbitR")
        }
        box(0,741,829,59,bg)
        label(bot ? "The computer is picking an opponent.":"Drag to rotate. Select a rival on the map, in the list or by number.",414,770,18,white)
    }
}
