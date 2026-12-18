import Cocoa
class GameView:NSView {
    let game=Match()
    var land:NSImage?, sounds=[String:NSSound](), mutedAudio=UserDefaults.standard.bool(forKey:"silent")
    var settings=Settings(),helpReturn=Panel.none,back=Panel.none,editor=0,started=false,notice=""
    var cachedYaw=0.0,orbitX=0.0
    var overview:NSImage?,cachedRevision = -1
    var fields=[NSTextField]()
    var targets=[(NSRect,String)](),hover="",drag="",keys=Set<UInt16>()
    var last=0.0, timer:Timer?
    var zoom:Double {min(bounds.width/1280,bounds.height/800)}
    var left:Double {(bounds.width-1280*zoom)/2}
    var top:Double {(bounds.height-800*zoom)/2}
    override var isFlipped:Bool {true}
    override var acceptsFirstResponder:Bool {true}
    func start(_ animate:Bool=true){
        if animate,let data=UserDefaults.standard.data(forKey:"matchOptions2"),var saved=try? JSONDecoder().decode(Settings.self,from:data) {
            if saved.names.count==3 {
                saved.names+=settings.names.dropFirst(3);saved.bots+=settings.bots.dropFirst(3);saved.picks+=settings.picks.dropFirst(3)
            }
            if saved.valid {settings=saved}
        }
        game.reset(settings)
        updatePanel(.setup)
        game.sound={ [weak self] name in
            guard let self=self,!self.mutedAudio else{return}
            if self.sounds[name]==nil {
                self.sounds[name]=NSSound(contentsOf:Bundle.main.url(forResource:name,withExtension:"wav")!,byReference:false)
                self.sounds[name]?.volume=0.55
            }
            if let clip=self.sounds[name],!clip.isPlaying {clip.play()}
        }
        guard animate else{return}
        last=ProcessInfo.processInfo.systemUptime
        let ticker=Timer(timeInterval:1/60,repeats:true){[weak self] _ in self?.tick()}
        RunLoop.main.add(ticker,forMode:.common);timer=ticker
    }
    func tick(){
        let t=ProcessInfo.processInfo.systemUptime,dt=min(t-last,0.06);last=t
        if game.panel != .none || game.phase == .over || window?.isMiniaturized==true {return}
        if game.canAim {
            let direction=(keys.contains(2) ? 1.0:0.0)-(keys.contains(0) ? 1.0:0.0)
            if direction != 0 {game.move(direction,dt)}
            for key in keys where [123,124,125,126].contains(key){adjust(key,dt*35)}
        }
        let wasChoosing=game.phase == .choosing
        game.update(dt)
        if game.phase == .choosing && !game.settings.bots[game.active] {needsDisplay = needsDisplay || !wasChoosing;return}
        if game.phase != .aim || !keys.isEmpty || Int(t*15) != Int((t-dt)*15) {needsDisplay=true}
    }
    func area(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ id:String) {
        targets.append((NSRect(x:x,y:y,width:w,height:h),id))
    }
    override func draw(_ dirtyRect:NSRect) {
        let ctx=NSGraphicsContext.current!.cgContext
        color(0x100f1c).setFill();bounds.fill()
        ctx.saveGState();ctx.translateBy(x:left,y:top);ctx.scaleBy(x:zoom,y:zoom)
        ctx.clip(to:CGRect(x:0,y:0,width:1280,height:800))
        NSGraphicsContext.current!.imageInterpolation = .none
        targets=[]
        if game.panel == .setup || game.panel == .loadout {lobby();ctx.restoreGState();return}
        if game.phase == .choosing || game.phase == .rotating {orbit()} else {world();hud();console()}
        if game.panel != .none || game.phase == .over {overlay()}
        ctx.restoreGState()
    }
    func tank(_ i:Int,_ x:Double,_ y:Double,_ angle:Double,_ s:Double,_ kick:Double=0,_ mirror:Bool=false){
        let ctx=NSGraphicsContext.current!.cgContext
        ctx.saveGState();ctx.translateBy(x:x,y:y);ctx.scaleBy(x:mirror ? -s:s,y:s)
        ctx.saveGState();ctx.rotate(by:-angle * .pi/180)
        image("gun"+String(i),-2-kick*10,-8,46,16);ctx.restoreGState()
        if game.ocean {image("ship"+String(i),-56,-37,112,64)}
        else {image("tank"+String(i),-40,-21,80,48)}
        ctx.restoreGState()
    }
    func world(){
        let ctx=NSGraphicsContext.current!.cgContext
        ctx.saveGState();ctx.clip(to:CGRect(x:0,y:88,width:1280,height:550))
        ctx.translateBy(x:round(sin(game.clock*109)*game.shake),y:round(cos(game.clock*95)*game.shake))
        image(scenes[game.settings.map],-6,0,1292,800)
        if game.ocean {
            for k in 0..<52 {
                let x=Double(k*153%1260)+8*sin(game.clock*1.7+Double(k))
                let y=Double(k*83%230+396)
                box(x,y,23,2,0xadeafa,0.28)
            }
        }
        if game.dirty {land=terrain(game);game.dirty=false}
        land?.draw(in:NSRect(x:0,y:0,width:1280,height:640),from:.zero,operation:.sourceOver,fraction:1,respectFlipped:true,hints:[.interpolation:NSImageInterpolation.none.rawValue])
        let t=game.current,i=game.active,p=game.pivot(i)
        if game.phase == .aim {
            var s=game.projectile(i,t.angle,t.power,t.weapon)
            let limit=game.physics ? 12:22
            for k in 0..<limit {
                s.advance(19/max(160,hypot(s.vx,s.vy)),game.wind)
                if s.y>game.floorY(s.x) {break}
                let alpha=1-Double(k)/Double(limit+1)
                let z=k<6 ? 7.0:5
                box(round(s.x)-z/2-1,round(s.y)-z/2-1,z+2,z+2,bg,alpha*0.45)
                box(round(s.x)-z/2,round(s.y)-z/2,z,z,white,alpha)
            }
        }
        for j in game.tanks.indices where game.phase != .rotating && game.visible(j) {
            let pos=game.pivot(j)
            if game.ocean {
                box(pos.x-51,pos.y+28,98,3,0xadffff,0.84)
            } else {box(pos.x-34,pos.y+27,68,4,bg,0.7)}
            let bob=game.ocean && game.floorY(pos.x)==516 ? round(2*sin(game.clock*2+Double(j)*2)):0
            tank(j,round(pos.x),round(pos.y+bob),j==i ? t.angle:27,1,game.recoils[j],pos.x>p.x)
            if game.tanks[j].muddy {
                for a in 0..<15 {block(pos.x-36+Double(a*17%65),pos.y+Double(a*11%21),11,9,a%2==0 ? 0x8a4528:0xc47135,2)}
            }
        }
        if game.phase == .aim || game.phase == .thinking {
            let x=p.x+(t.angle>90 ? 46:-46),y=p.y-83+round(sin(game.clock*4)*3)
            let str=game.phase == .thinking ? "AIMING" : game.name(i)
            let w=max(58.0,ceil((str as NSString).size(withAttributes:[.font:NSFont.systemFont(ofSize:15,weight:.heavy),.kern:1.0]).width)+20)
            let anchor=clamp(x,w/2+5,1275-w/2)
            block(anchor-w/2,y-13,w,28,bg)
            label(str,anchor,y+1,15,teams[i],0.5,.heavy,1)
            for k in 0...3 {box(anchor-8+Double(k*2),y+18+Double(k*3),16-Double(k*4),3,teams[i])}
        }
        for s in game.shots where s.age>=0 {
            for (k,v) in s.trail.enumerated() {
                let a=Double(k+1)/Double(s.trail.count)
                box(v.x-3,v.y-3,6,6,white,a*0.78)
            }
            if s.y<108 {
                block(s.x-18,99,36,25,bg)
                label("▲",s.x,111,15,gold)
            } else {
                dot(s.x,s.y,13,0xff9427,0.44);dot(s.x,s.y,8,bg);dot(s.x,s.y,6,gold);dot(s.x-1,s.y-2,3,white)
            }
        }
        for b in game.blasts {
            if game.ocean && b.y>475 && b.age<0.5 {
                let f=b.age*2
                for j in -9...9 {
                    let q=Double(j)
                    let h=(1-f)*f*(165+100*sin(q*3.7))
                    box(b.x+q*13*f,516-h,5,11,0xbaffff,1-f)
                }
            }
            if b.kind==6 {mushroom(b);continue}
            let u=b.age/0.52,r=b.r*sqrt(u)
            if b.kind==9 {box(b.x-16,90,32,b.y-90,gold,1-u);box(b.x-7,90,14,b.y-90,white,1-u)}
            if b.kind==7 {
                for j in 0..<46 {
                    let q=Double(j),x=b.x+(1-q/46)*sin(q*4.2+u*3)*20
                    box(x-6,q*b.y/46,12,b.y/46+4,0x59e8ff,1-u)
                }
            }
            if b.kind==8 || b.kind==12 {
                color(0xec8bff,1-u).setStroke()
                let ring=NSBezierPath(ovalIn:CGRect(x:b.x-r,y:b.y-r,width:r*2,height:r*2));ring.lineWidth=6;ring.stroke()
            }
            let palette=b.kind>=13 ? [0x71352d,0x97512a,0xd77f38,0xffb762]:[7,8,12].contains(b.kind) ? [0x7853ed,0xc896ff,0x7ff6ff,white]:[0xfc4638,0xff9428,0xffdf54,0xffffdf]
            for (k,n) in palette.enumerated() {
                let rr=r*max(0,1-Double(k)*0.19-u*Double(k)*0.15)
                for j in -10...10 {
                    let w=round(sqrt(Double(100-j*j))*rr/40)*4
                    box(b.x-w,b.y+Double(j)*rr/10,2*w,ceil(rr/10),n,1-u)
                }
            }
        }
        for s in game.sparks {box(s.x,s.y,s.size,s.size,[white,gold,0xff5323,0xff9c28,0x5c3357][s.color],min(1,s.life*4))}
        for a in game.labels {
            let str=(a.value>0 ? "+":"")+String(a.value),x=clamp(a.x,54,1226)
            pixel(str,x+2,a.y+4,4,bg);pixel(str,x,a.y,4,a.value<0 ? 0xff6d52:0xfffa98)
        }
        ctx.restoreGState()
        if game.canAim {area(0,94,1280,540,"aim")}
    }
    func mushroom(_ b:Blast){
        let u=b.age/1.08,z=min(1,u*3.8),a=min(1,(1-u)*3),y=b.y-z*170
        dot(b.x,b.y,b.r*sqrt(u),0xff8b1b,(1-u)*0.42)
        func puff(_ x:Double,_ y:Double,_ r:Double,_ n:Int){
            let radius=Int(r/5)
            if radius==0 {return}
            for i in -radius...radius {
                let w=5*max(1,round(sqrt(Double(radius*radius-i*i))))
                box(round(x/5)*5-w,round(y/5)*5+Double(i)*5,w*2,5,n,a)
            }
        }
        for i in 0...22 {
            let q=Double(i),v=b.y-q*7*z
            puff(b.x+sin(q*2)*14*z,v,(30+cos(q*0.3)*10)*z,0xc14838)
            puff(b.x+sin(q*2)*12*z,v,24*z,0xff9328)
            puff(b.x+sin(q)*7*z,v,13*z,0xffea82)
        }
        for j in -8...8 {
            let q=Double(j),x=b.x+q*18*z,r=(48-abs(q)*2+sin(q*4)*9)*z
            let v=y+(q*q*0.46+cos(q*3.4)*6)*z
            puff(x,v,r,0xa73542)
            puff(x,v-11*z,r*0.96,0xf76624)
            puff(x,v-24*z,r*0.82,0xffb326)
            puff(x,v-36*z,r*0.54,0xffeb82)
            puff(x,b.y-6*z,17*z,0xff9526)
        }
        for j in -5...5 {
            let q=Double(j)
            puff(b.x+q*18*z,y+(22-q*q*0.6)*z,(20+sin(q*4)*6)*z,0xff9526)
            puff(b.x+q*18*z,y+(10-q*q*0.55)*z,18*z,0xffd83d)
        }
        box(b.x-168*z,b.y-8,336*z,7,0xffdc57,a)
    }
    func hud(){
        box(0,0,1280,94,bg);box(0,90,1280,4,edge)
        for (i,l) in [(game.active,true),(game.target,false)] where game.tanks.indices.contains(i) {
            let x=l ? 118.0:1162.0,align=l ? 0.0:1.0
            let n=teams[i]
            tank(i,l ? 61:1219,49,26,0.8,0,!l)
            label("P"+String(i+1)+"   "+game.name(i),x,24,17,n,align,.heavy,0.6)
            let score=game.tanks[i].score
            pixel(String(format:"%03d",score),x,58,4,white,align)
            let off=Double(max(3,String(score).count))*24+7
            label("PTS",x+(l ? off : -off),64,13,muted,align,.heavy,1)
            box(l ? 0:1020,90,260,4,n)
        }
        pixel("ROUND "+String(game.round)+"/8",640,33,3,white)
        if game.tanks.indices.contains(game.target) {
            label("RANGE   "+String(Int(game.range(game.target).rounded())),640,67,17,gold,0.5,.heavy,1.6)
        }
        if game.canAim {
            block(920,116,221,46,hover=="retarget" ? edge:bg)
            label("T    Change target",1030,139,17,white)
            area(920,116,221,46,"retarget")
        }
        // wind and match controls
        block(24,116,172,46,bg)
        if !game.physics {label("CLASSIC  ·  CALM",110,139,15,white,0.5,.heavy,0.6)} else {
        label("WIND",43,139,14,muted,0,.heavy,1.2)
        pixel(String(abs(Int(game.wind))),119,139,3,white)
        if game.wind==0 {box(145,137,26,4,muted)}
        else {
            box(142,137,31,4,gold);chevron(game.wind>0 ? 170:144,139,game.wind>0,gold)
        }
        }
        if game.slowed {
            block(210,116,100,46,bg);label("MUD",260,139,14,gold)
        }
        for (x,id) in [(1154.0,"audio"),(1210.0,"pause")] {
            block(x,116,46,46,hover==id ? edge:bg);area(x,116,46,46,id)
            if id=="pause"{box(x+14,129,6,20,white);box(x+26,129,6,20,white)}
            else {
                box(x+9,135,6,9,white)
                for k in 0...4 {box(x+14+Double(k*2),135-Double(k*2),2,9+Double(k*4),white)}
                if mutedAudio {label("×",x+33,139,19,0xff7457)}
                else {box(x+27,135,3,9,white);box(x+33,132,3,15,white)}
            }
        }
        if game.phase == .settle && game.gained==0 {
            block(565,120,150,40,bg);pixel("MISS",640,140,3,white)
        }
    }
    func slider(_ x:Double,_ title:String,_ value:String,_ f:Double,_ n:Int,_ id:String) {
        label(title,x,670,15,muted,0,.heavy,1.6)
        pixel(value,x+242,671,3,n,1)
        box(x,701,242,16,0x100f20)
        let w=round(232*f)
        for k in 0..<29 {box(x+5+Double(k*8),705,6,8,Double(k*8)<w ? n:edge)}
        block(x+w-2,696,14,26,hover==id ? n:white,2)
        if game.canAim {area(x-12,652,266,88,id)}
    }
    func console(){
        let g=game,t=g.current,k=t.weapon
        box(0,634,1280,166,panelColor);box(0,634,1280,4,edge)
        for x in [346.0,648.0,950.0]{box(x,657,2,70,edge)}
        label("WEAPON",34,666,14,muted,0,.heavy,1.1)
        label(terrainTags[k].uppercased(),147,666,13,terrainTags[k]=="No crater" ? 0x85efc0:gold,0,.heavy)
        label(k==0 ? "∞" : "× "+String(t.ammo[k]),313,666,k==0 ? 25:18,gold,1,.heavy)
        for (x,id) in [(34.0,"prev"),(279.0,"next")] {
            block(x,689,36,40,hover==id ? 0x585278:edge)
            chevron(x+17,709,id=="next",white,2.5)
            if g.canAim {area(x-3,686,42,46,id)}
        }
        image("ammo"+String(k),83,681,60,53)
        label(weapons[k].uppercased(),146,708,18,hover=="weapons" ? gold:white,0,.heavy,0.6)
        if g.canAim {area(78,650,194,85,"weapons")}
        slider(376,"ANGLE",String(Int(t.angle.rounded()))+"°",(t.angle-5)/170,teams[g.active],"angle")
        slider(678,"POWER",String(Int(t.power.rounded())),(t.power-10)/90,gold,"power")
        let text=g.phase == .aim ? "FIRE" : (g.phase == .thinking ? "CPU" : "WAIT")
        button(980,656,266,76,text,"fire",g.canAim,true)
        box(0,746,1280,54,bg)
        func hint(_ x:Double,_ keys:String,_ name:String) {
            let w=keys=="SPACE" ? 64.0:50
            block(x,761,w,26,edge,3);label(keys,x+w/2,774,13,white,0.5,.heavy,1.0)
            label(name,x+w+10,774,15,muted,0,.semibold)
        }
        hint(34,"A  D","Move");hint(258,"←  →","Angle");hint(429,"↑  ↓","Power");hint(606,"Q  E","Weapon");hint(794,"SPACE","Fire")
        for j in 0..<8 {box(146+Double(j*8),769,5,11,Double(j)*8<g.fuel ? teams[g.active]:edge)}
        label("How to play",1220,774,16,hover=="help" ? gold:white,1)
        label("?",1239,774,17,gold);area(1100,750,170,50,"help")
    }
    func button(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ title:String,_ id:String,_ bright:Bool=false,_ big:Bool=false) {
        let over=hover==id
        block(x,y,w,h,bright ? 0xb55121:0x0e0d1e,6)
        block(x,y,w,h-6,bright ? (over ? 0xffdb64:gold):(over ? 0x544e79:0x393551),6)
        box(x+6,y,w-12,3,bright ? 0xffe996:0x5e597b)
        let n=bright ? 0x291c30:white
        if big {
            let flame=title=="FIRE"
            if flame {
                let a=x+62,b=y+h/2-3
                dot(a,b,14,n);dot(a,b,10,over ? 0xffdb64:gold)
                box(a-19,b-2,10,4,n);box(a+9,b-2,10,4,n);box(a-2,b-19,4,10,n);box(a-2,b+9,4,10,n);box(a-2,b-2,4,4,n)
            }
            pixel(title,x+w/2+(flame ? 24:0),y+h/2-3,5,n)
        } else {label(title,x+w/2,y+h/2-3,18,n,0.5,.heavy,0.5)}
        if id != "fire" || game.canAim {area(x,y,w,h,id)}
    }
}

extension GameView {
    func overlay(){
        targets=[]
        box(0,0,1280,800,0x08081a,0.73)
        func card(_ h:Double,_ title:String,_ w:Double=620){
            let y=400-h/2
            block(640-w/2,y+8,w,h,0x0c091a,10)
            block(640-w/2,y,w,h,edge,10)
            block(644-w/2,y+4,w-8,h-8,panelColor,8)
            pixel(title,640,y+50,4,gold)
        }
        switch game.panel {
        case .pause:
            card(430,"PAUSED",460)
            button(472,282,336,54,"Resume","resume",true)
            button(472,347,336,54,"New match","setup")
            button(472,412,336,54,"How to play","help")
            button(472,477,336,54,mutedAudio ? "Sound off":"Sound on","audio")
            label("Esc to resume",640,574,16,muted)
        case .setup,.loadout:break
        case .help:
            card(600,"HOW TO PLAY",762)
            label("Highest score after eight shots each wins.",640,205,23,white)
            let lines=[("Aim","Drag from your vehicle toward the sky, or use ← and →."),
                       ("Power","Drag farther to shoot harder, or use ↑ and ↓."),
                       ("Move","Hold A or D. Your fuel refills each turn."),
                       ("Weapon","Click its name for details or cycle with Q and E."),
                       ("Fire","Click FIRE or press Space. Watch the wind arrow."),
                       ("Score","Hit your rival for points. Self-hits cost points.")]
            for (i,pair) in lines.enumerated(){
                let y=268+Double(i)*46
                label(pair.0,310,y,18,teams[0],0,.heavy);label(pair.1,424,y,18,white,0,.medium)
            }
            label("Physics Off keeps arcs and collisions. Physics On adds wind.",640,557,17,muted)
            label("Pick a rival on the map. Press T before firing to switch targets.",640,583,17,muted)
            button(492,619,296,54,"Got it","cancel",true)
        case .arsenal:
            card(626,"WEAPONS",772)
            for (row,k) in ([0]+game.settings.picks[game.active]).enumerated() {
                let y=181+Double(row)*72,id="pick"+String(k),a=game.current.ammo[k]
                block(285,y,710,64,hover==id ? edge:bg)
                image("ammo"+String(k),296,y+4,64,56)
                label(weapons[k],377,y+32,20,k==game.current.weapon ? gold:white,0,.heavy)
                label(tips[k],500,y+22,16,white,0,.medium)
                label(terrainTags[k],500,y+44,14,gold,0,.bold)
                label(k==0 ? "∞":"× "+String(a),967,y+32,20,a>0 ? gold:muted,1)
                if a>0 {area(285,y,710,64,id)}
            }
            button(506,632,268,52,"Back","cancel")
        case .none:
            let best=game.tanks.map{$0.score}.max()!
            let high=game.tanks.indices.filter{game.tanks[$0].score==best}
            card(660,high.count>1 ? "DRAW":"VICTORY",714)
            label(high.count>1 ? "Tied for first":game.name(high[0])+" wins!",640,173,24,gold)
            let ranking=game.tanks.indices.sorted{game.tanks[$0].score>game.tanks[$1].score}
            for (row,i) in ranking.enumerated() {
                let y=225+Double(row*50)
                block(336,y-21,608,43,bg)
                label("P"+String(i+1),359,y,17,teams[i],0,.heavy)
                label(game.name(i),430,y,18,white,0)
                label(String(game.tanks[i].score)+" pts",910,y,19,gold,1)
            }
            button(365,632,244,61,"Pick weapons","rematch",true)
            button(668,632,244,61,"New match","setup")
        }
    }
    func updatePanel(_ p:Panel) {
        keys=[];hover="";drag="";game.panel=p;syncFields();needsDisplay=true
    }
    func cancel(){
        switch game.panel {
        case .help:updatePanel(helpReturn)
        case .loadout:updatePanel(.setup)
        case .setup:if started {updatePanel(back)}
        case .pause,.arsenal:updatePanel(.none)
        case .none:if game.phase != .over {updatePanel(.pause)}
        }
    }
    func act(_ id:String){
        let g=game
        switch id {
        case "orbitL","orbitR":
            g.yaw += (id=="orbitL" ? 1.0:-1.0)*Double.pi/6
        case "retarget":keys=[];drag="";g.retarget()
        case "fire": if g.canAim {keys=[];drag="";g.launch()}
        case "prev":if g.canAim {g.cycle(-1)}
        case "next":if g.canAim {g.cycle(1)}
        case "pause","resume","cancel":cancel()
        case "audio":mutedAudio.toggle();UserDefaults.standard.set(mutedAudio,forKey:"silent");g.sound("tick")
        case "weapons":if g.canAim {updatePanel(.arsenal)}
        case "help":helpReturn=g.panel;updatePanel(.help)
        case "rematch":settings=g.settings;editor=0;back = .none;updatePanel(.loadout)
        default:configAction(id)
        }
        needsDisplay=true
    }
    func adjust(_ key:UInt16,_ amt:Double){
        let i=game.active,t=game.current
        if key==123 || key==124 {
            game.tanks[i].angle=clamp(t.angle+amt*(key==123 ? 1 : -1),5,175)
        } else {game.tanks[i].power=clamp(t.power+amt*(key==126 ? 1 : -1),10,100)}
    }
    override func keyDown(with event:NSEvent) {
        if event.isARepeat {return}
        let k=event.keyCode
        if k==53 {cancel();return}
        if k==36 && game.panel == .setup {act("loadout");return}
        if k==36 && game.panel == .loadout {act("start");return}
        if k==46 {act("audio");return}
        if game.panel == .none && game.phase == .choosing && !game.settings.bots[game.active] {
            if k==123 || k==124 {act(k==123 ? "orbitL":"orbitR");return}
            let n=Int(event.charactersIgnoringModifiers ?? "") ?? 0
            if (1...game.count).contains(n) {act("target"+String(n-1))}
            return
        }
        guard game.canAim else{return}
        switch k {
        case 17:act("retarget")
        case 12:act("prev")
        case 14:act("next")
        case 49,36:act("fire")
        case 0,2:keys.insert(k);game.move(k==0 ? -1:1,0.03)
        case 123...126:
            if event.modifierFlags.contains(.shift) {adjust(k,5)}
            else {adjust(k,1);keys.insert(k)}
        default:break
        }
        needsDisplay=true
    }
    override func keyUp(with event:NSEvent){keys.remove(event.keyCode)}
    func point(_ e:NSEvent)->NSPoint {
        let p=convert(e.locationInWindow,from:nil)
        return NSPoint(x:(p.x-left)/zoom,y:(p.y-top)/zoom)
    }
    func hit(_ p:NSPoint)->String {targets.last(where:{$0.0.contains(p)})?.1 ?? ""}
    override func mouseMoved(with event:NSEvent){
        let id=hit(point(event))
        if id != hover {hover=id;needsDisplay=true}
    }
    override func mouseDown(with event:NSEvent){
        let p=point(event),id=hit(p)
        if !fields.isEmpty {window?.makeFirstResponder(self)}
        if id=="orbit" {drag=id;orbitX=p.x;return}
        if ["aim","angle","power"].contains(id){drag=id;aim(p)}
        else {act(id)}
    }
    override func mouseUp(with event:NSEvent){drag=""}
    override func mouseDragged(with event:NSEvent){
        let p=point(event)
        if drag=="orbit" {
            game.yaw-=(p.x-orbitX)/190;orbitX=p.x;needsDisplay=true
        } else {aim(p)}
    }
    func aim(_ p:NSPoint){
        guard game.canAim else{return}
        let i=game.active,pos=game.pivot(i)
        if drag=="aim" {
            let dx=(p.x-pos.x),dy=pos.y-p.y
            if hypot(dx,dy)<15 {return}
            game.tanks[i].angle=clamp(atan2(max(0,dy),dx)*180 / .pi,5,175)
            game.tanks[i].power=clamp(hypot(dx,dy)/3.8,10,100)
        } else if drag=="angle" {game.tanks[i].angle=round(5+170*clamp((p.x-381)/232,0,1))}
        else if drag=="power" {game.tanks[i].power=round(10+90*clamp((p.x-683)/232,0,1))}
        needsDisplay=true
    }
}
