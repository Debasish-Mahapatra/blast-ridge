import Cocoa
func runTests(){
    let v=GameView(frame:NSRect(x:0,y:0,width:1280,height:800))
    v.start(false);v.game.sound={_ in};v.mutedAudio=false
    func snap(_ name:String){
        let img=raster(1280,800){NSGraphicsContext.current!.cgContext.setShouldAntialias(true);v.draw(v.bounds)}
        let rep=img.representations[0] as! NSBitmapImageRep
        try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:name+".png"))
    }
    let g=v.game
    v.act("count8");v.act("map0")
    precondition(v.fields.count==8)
    for i in 0..<8 {v.fields[i].stringValue=["Maya","Rio","Sky","Orion","Luna","Kai","Alex","Bea"][i]}
    v.saveNames();snap("eight")
    v.act("loadout");v.act("randomAll");v.act("player7");snap("loadout")
    precondition(v.settings.picks.allSatisfy{Set($0).count==5})
    v.act("start")
    precondition(g.phase == .choosing && g.count==8 && g.active==0)
    g.launch();g.select(0);precondition(g.phase == .choosing && g.target == -1)
    v.hover="target3";snap("overview")
    let prevYaw=g.yaw
    v.act("orbitL");precondition(g.yaw != prevYaw);snap("left")
    v.act("orbitR");precondition(abs(g.yaw-prevYaw)<0.001)
    precondition(v.hit(NSPoint(x:1060,y:430))=="target3")
    v.act("target6")
    precondition(g.phase == .rotating && g.target==6)
    g.update(0.42);snap("rotation");g.update(0.30);snap("tilt");g.update(0.31);snap("aim")
    precondition(g.canAim && v.hit(NSPoint(x:1120,y:690))=="fire")
    let old=g.current.place
    g.move(1,0.1)
    let fuel=g.fuel,new=g.current.place
    v.act("retarget");v.act("target5");g.update(1)
    precondition(g.target==5 && (new-old).length>0 && (g.current.place-new).length<0.01 && g.fuel==fuel)
    v.act("fire");v.act("pause");let x=g.shots[0].x;g.update(0.1);precondition(x==g.shots[0].x);v.act("resume")
    for turn in 0..<64 {
        if turn>0 {
            precondition(g.phase == .choosing && g.active==turn%8 && g.round==turn/8+1)
            let other=(g.active+g.round%7+1)%8
            v.act("target"+String(other));g.update(1)
            precondition(g.canAim && g.target==other && g.current.x<g.tanks[other].x)
            precondition(abs(g.lateral(other))<0.001 && abs(g.lateral(g.active))<0.001)
            v.act("fire")
        }
        for _ in 0..<480 where g.phase != .choosing && g.phase != .over {g.update(1/30)}
    }
    precondition(g.phase == .over)
    print("64 local turns passed")
    snap("over")
    var cfg=Settings();cfg.count=4;cfg.bots[1]=false
    g.reset(cfg);g.select(2);g.update(1)
    let surface=g.floorY(640)
    g.explode(Shot(x:640,y:surface,vx:0,vy:0,kind:10))
    let crater=g.floorY(640)
    precondition(crater>surface+5)
    g.next();g.select(3);g.update(1)
    print("Ground at crossing",surface,crater,g.floorY(640))
    precondition(abs(g.floorY(640)-crater)<0.001)
    g.retarget();snap("crossing")
    for map in scenes.indices {
        cfg.map=map;cfg.count=map+3;g.reset(cfg);snap(scenes[map]);g.select(1);g.update(1)
        snap("shot"+String(map))
    }
    for k in weapons.indices {
        var cfg=Settings();cfg.bots[1]=false;cfg.picks[0]=k==0 ? []:[k]
        g.reset(cfg);g.select(1);g.update(1);g.pick(k)
        if k==4 {g.tanks[0].power=55}
        g.launch()
        for _ in 0..<720 where g.phase == .flying {g.update(1/60)}
        precondition(g.phase == .settle)
        print(weapons[k],g.gained,g.ground != g.original)
        precondition((g.ground==g.original)==(terrainTags[k]=="No crater"))
        if k==13 {g.next();precondition(g.fuel==32)}
    }
    var samples=0
    for map in 0...5 {
        for players in 2...8 {
            for hard in [false,true] {
                var cfg=Settings()
                cfg.count=players;cfg.bots=(0..<8).map{$0>0 && ($0%2==1 || hard)};cfg.physics=hard;cfg.map=map;cfg.level=samples%3
                for i in 0..<players {cfg.picks[i]=Array((1...15).shuffled().prefix(5))}
                g.reset(cfg,samples%3)
                var turns=0
                for _ in 0..<20000 {
                    if g.phase == .over {break}
                    if g.phase == .choosing && !cfg.bots[g.active] {
                        g.select((g.active+1)%players)
                    }
                    if g.canAim {
                        turns+=1;precondition(!cfg.bots[g.active])
                        let k=cfg.picks[g.active].filter{g.current.ammo[$0]>0}.randomElement() ?? 0
                        g.pick(k);g.launch()
                    }
                    precondition((g.wind != 0)==hard)
                    g.update(1/15)
                }
                precondition(g.phase == .over && g.round==8 && g.active==players-1 && turns==8*cfg.bots.prefix(players).filter{!$0}.count)
                precondition(g.tanks.allSatisfy{$0.ammo.allSatisfy{$0>=0}})
                precondition(g.arena.heights.allSatisfy{$0<=606 && $0>=262})
                samples+=1
            }
        }
    }
    print(samples,"mixed matches passed")
}
