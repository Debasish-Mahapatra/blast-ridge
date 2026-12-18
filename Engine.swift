import Foundation

func clamp<T:Comparable>(_ v:T,_ lo:T,_ hi:T)->T { min(hi,max(lo,v)) }
struct Tank {
    var x:Double
    var place=Point(0,0)
    var angle=43.0, power=71.0, score=0, weapon=0
    var ammo=Array(repeating:0,count:16)
    var muddy=false
}
let weapons=["Shell","Heavy","Trident","Cluster","Bouncer","Comet","Nuke","Tesla","Pulse","Sunbeam","Nova","Meteors","Echo","Mud bomb","Dozer","Dirt wall"]
let tips=["Single shot. Unlimited supply.","Wide explosive crater.","Three shots in a fan.","Five bombs at the apex.","Skips off the surface.","A second hit from above.","Massive mushroom cloud.","Lightning arcs to a rival.","Three shock waves.","Vertical precision strike.","Carves a giant crater.","Rains five fiery rocks.","Twin flanking blasts.","Coats rivals. Halves fuel.","Pushes soil forward.","Raises a steep barrier."]
let radii=[70.0,101,57,51,89,79,205,125,110,65,172,56,72,93,100,118]
let damage=[100.0,136,55,41,130,96,275,165,73,235,218,58,80,92,120,70]
let stocks=[99,2,2,2,2,1,1,2,1,1,1,1,2,2,2,2]
let terrainTags=["Crater","Crater","Crater","Crater","Crater","Crater","No crater","No crater","No crater","No crater","Crater","Crater","No crater","Adds mud","Moves dirt","Adds dirt"]
let scenes=["canyon","peak","meadow","city","lava","ocean"]
let maps=["Sunset Canyon","Frost Peaks","Windmill Vale","Neon Bay","Lava Basin","Open Ocean"]
let step=1.0/120
struct Settings:Codable {
    var count=2, bots=[false,true,false,false,false,false,false,false], names=["Player 1","CPU","Player 3","Player 4","Player 5","Player 6","Player 7","Player 8"]
    var level=1,map=0,physics=false
    var picks=Array(repeating:[2,6,7,10,13],count:8)
    var valid:Bool {
        (2...8).contains(count) && bots.count==8 && !bots[0] && names.count==8 && names.allSatisfy{!$0.isEmpty && $0.count<=12} && (0...2).contains(level) && scenes.indices.contains(map) && picks.count==8 && picks.allSatisfy{$0.count<=5 && Set($0).count==$0.count && $0.allSatisfy{(1...15).contains($0)}}
    }
}
struct Point {
    var x:Double,y:Double
    init(_ x:Double,_ y:Double){self.x=x;self.y=y}
}
struct Shot {
    var x:Double,y:Double,vx:Double,vy:Double,kind:Int
    var stage=0, age=0.0, trail=[Point](), gravity=250.0
    mutating func advance(_ dt:Double,_ wind:Double) {
        let a=(kind==5 || kind==11) && stage==1 ? 0:wind*3
        x += vx*dt+a*dt*dt/2
        y += vy*dt+gravity*dt*dt/2
        vx += a*dt;vy += gravity*dt;age += dt
    }
}
struct Spark {
    var x:Double,y:Double,vx:Double,vy:Double,life:Double,color:Int,size:Double
}
struct Blast {
    var x:Double,y:Double,r:Double,kind:Int,age=0.0
}
struct Popup {
    var x:Double,y:Double,value:Int,player:Int,age=0.0
}
enum Phase {case choosing,rotating,aim,thinking,flying,settle,over}
enum Panel {case none,pause,setup,loadout,help,arsenal}
final class Match {
    var tanks=[Tank](), active=0, round=1, wind=2.0, fuel=64.0
    let arena=Arena()
    var yaw = -0.38
    var axis=Point(1,0),center=Point(0,0),target = -1
    var hasAimed=Array(repeating:false,count:8)
    var settings=Settings()
    var ocean:Bool {settings.map==5}
    var physics:Bool {settings.physics}
    var count:Int {settings.count}
    var difficulty:Int {settings.level}
    var variant=0
    var slowed=false
    var phase=Phase.aim, panel=Panel.none
    var shots=[Shot](), sparks=[Spark](), blasts=[Blast](), labels=[Popup]()
    var ground=[Double](), original=[Double](), dirty=true
    var delay=0.0, clock=0.0, shake=0.0, elapsed=0.0, recoils=[0.0,0.0,0.0], gained=0
    var sound:(String)->Void={_ in}
    var current:Tank {tanks[active]}
    var canAim:Bool {phase == .aim && panel == .none}
    func name(_ i:Int)->String {settings.names[i]}
    func breeze()->Double {physics ? Double([-9,-7,-5,-3,-2,2,3,5,7,9].randomElement()!) : 0}
    func reset(_ config:Settings=Settings(),_ shape:Int=0) {
        precondition(config.valid)
        settings=config;variant=shape
        tanks=(0..<count).map {i in
            let bearing=Double.pi+2*Double.pi*Double(i)/Double(count)
            var t=Tank(x:0)
            t.place=Point(cos(bearing)*446,sin(bearing)*446)
            t.power=physics ? 71:68
            t.ammo[0]=99
            for k in config.picks[i] {t.ammo[k]=stocks[k]}
            return t
        }
        active=0;round=1;slowed=false;wind=breeze();fuel=64
        shots=[];sparks=[];blasts=[];labels=[];shake=0;clock=0;elapsed=0;recoils=Array(repeating:0,count:count)
        panel = .none;phase = .aim;dirty=true
        arena.build(config.map,shape,tanks.map{$0.place})
        yaw = -0.38;center=Point(0,0);axis=Point(1,0);refreshSlice()
        hasAimed=Array(repeating:false,count:count)
        beginTurn()
    }
    func floorY(_ x:Double)->Double {arena.height(location(x))}
    func pivot(_ i:Int)->Point {Point(tanks[i].x,arena.height(tanks[i].place)-27)}
    func angle(_ i:Int,_ a:Double)->Double {a*Double.pi/180}
    func projectile(_ i:Int,_ degrees:Double,_ power:Double,_ kind:Int)->Shot {
        let p=pivot(i),a=angle(i,degrees),v=6.45*power
        return Shot(x:p.x+cos(a)*47,y:p.y-sin(a)*47,vx:cos(a)*v,vy:-sin(a)*v,kind:kind)
    }
    func move(_ dir:Double,_ dt:Double) {
        let dx=dir*min(fuel,dt*82),x=current.x+dx
        let v=location(x)
        if !canAim || v.length>544 || x<48 || x>1232 || tanks.indices.contains(where:{$0 != active && (tanks[$0].place-v).length<125}) || abs(floorY(x)-floorY(current.x))>9 {return}
        tanks[active].place=v;tanks[active].x=x;fuel=max(0,fuel-abs(dx))
    }
    func pick(_ i:Int) {
        guard current.ammo[i]>0 else{return}
        tanks[active].weapon=i;sound("tick")
    }
    func cycle(_ dir:Int) {
        var i=current.weapon
        repeat {i=(i+dir+weapons.count)%weapons.count} while current.ammo[i]==0
        pick(i)
    }
    func launch() {
        guard (phase == .aim || phase == .thinking) && panel == .none else{return}
        let t=current,k=t.weapon
        guard t.ammo[k]>0 else{return}
        if k != 0 {tanks[active].ammo[k]-=1}
        phase = .flying;gained=0;hasAimed[active]=true
        for da in (k==2 ? [-3.5,0,3.5]:[0]) {
            shots.append(projectile(active,t.angle+da,t.power,k))
        }
        sound("fire");shake=2;recoils[active]=1
        let b=shots[k==2 ? 1:0]
        debris(b.x,b.y,14,0.23)
    }
    func debris(_ x:Double,_ y:Double,_ n:Int,_ life:Double) {
        for _ in 0..<n {
            sparks.append(Spark(x:x,y:y,vx:.random(in:-160...160),vy:.random(in:-290...22),life:.random(in:0.1...life),color:Int.random(in:0...4),size:Double.random(in:3...10)))
        }
    }
    func explode(_ s:Shot) {
        let k=s.kind,r=radii[k]
        var x=s.x,y=s.y
        var impact=location(x)
        if k==7,let victim=tanks.indices.filter({$0 != active}).min(by:{(tanks[$0].place-impact).length<(tanks[$1].place-impact).length}),(tanks[victim].place-impact).length<148 {
            impact=tanks[victim].place;x=tanks[victim].x;y=pivot(victim).y
        }
        if k==9 {y=floorY(x)-18}
        blasts.append(Blast(x:x,y:y,r:r,kind:k))
        debris(x,y,k==3 ? 18:38,0.8)
        sound(k==6 ? "boom":"blast");shake=k==6 ? 9:5
        for i in tanks.indices {
            let p=pivot(i),dist=hypot((tanks[i].place-impact).length,p.y+7-y)
            let points=Int((damage[k]*clamp(1-(dist-27)/r,0,1)).rounded())
            if points>0 {
                if k==13 {tanks[i].muddy=true}
                let delta=i==active ? -points:points
                tanks[active].score+=delta;gained+=delta
                labels.append(Popup(x:p.x,y:p.y-44-Double(labels.count)*34,value:delta,player:active))
            }
        }
        if [6,7,8,9,12].contains(k) {return}
        let crater=r*(physics ? 0.82:0.68)
        let base=ocean ? 516.0:606.0
        let dir=s.vx>=0 ? 1.0 : -1.0
        arena.deform(impact,y,k,axis*dir,crater,base)
        refreshSlice()
    }
    func hitTank(_ s:Shot)->Bool {
        for i in tanks.indices where i != active || s.age>0.24 {
            let p=pivot(i)
            if hypot((tanks[i].place-location(s.x)).length*0.68,p.y+6-s.y)<22 {return true}
        }
        return false
    }
    func flight() {
        var keep=[Shot]()
        for var b in shots {
            if b.age<0 {
                b.age+=step
                if b.age>=0 {explode(b)} else {keep.append(b)}
                continue
            }
            if b.trail.isEmpty || hypot(b.x-b.trail.last!.x,b.y-b.trail.last!.y)>9 {
                b.trail.append(Point(b.x,b.y));if b.trail.count>26 {b.trail.removeFirst()}
            }
            b.advance(step,wind)
            if b.x < -5 || b.x>1285 || b.y>645 || b.age>7 {continue}
            if b.kind==3 && b.stage==0 && b.vy>=0 {
                for f in -2...2 {
                    var child=b;child.stage=1;child.vx += Double(f)*22;child.vy=Double(abs(f)) * -4;child.trail=[]
                    keep.append(child)
                }
                sound("tick");debris(b.x,b.y,10,0.22);continue
            }
            let tank=hitTank(b)
            if tank || b.y>=floorY(b.x) {
                if b.kind==4 && b.stage==0 && !tank {
                    b.stage=1;b.y=floorY(b.x)-4;b.vx*=0.62;b.vy = -max(95,abs(b.vy)*0.5)
                    debris(b.x,b.y,13,0.3);sound("bounce");keep.append(b)
                } else {
                    explode(b)
                    if b.stage==0 {
                        if b.kind==5 || b.kind==11 {
                            let n=b.kind==5 ? 0:2
                            for i in -n...n {
                                keep.append(Shot(x:b.x+Double(i*38),y:5-Double(abs(i)*96),vx:0,vy:570,kind:b.kind,stage:1))
                            }
                        } else if b.kind==8 || b.kind==12 {
                            for i in [-1.0,1] {
                                let x=clamp(b.x+(b.kind==8 ? 0:i*50),2,1278)
                                keep.append(Shot(x:x,y:floorY(x)-20,vx:0,vy:0,kind:b.kind,stage:1,age:i<0 ? -0.32:-0.64))
                            }
                        }
                    }
                }
            } else {keep.append(b)}
        }
        shots=keep
        if keep.isEmpty {
            phase = .settle;delay=1.32
            if gained>0 {sound("hit")}
        }
    }
    func next() {
        if active==count-1 {
            if round==8 {phase = .over;sound("win");return}
            round+=1;wind=breeze()
        }
        active=(active+1)%count;slowed=tanks[active].muddy;fuel=slowed ? 32:64
        tanks[active].muddy=false
        if current.ammo[current.weapon]==0 {tanks[active].weapon=0}
        beginTurn()
    }
    func plan() {
        // Sample ballistics against the current terrain, then apply a difficulty-dependent aiming error.
        let target=pivot(self.target),err=[208.0,114.0,32.0][difficulty]
        let tx=clamp(target.x+Double.random(in:-err...err),40,1240)
        let ty=floorY(tx)-16
        var best=Double.infinity,chosen=(55.0,74.0)
        let preferred=Double.random(in:34...64)
        let reverse=tx<current.x
        for a in stride(from:24.0,through:77.0,by:2) {
            for power in stride(from:24.0,through:100.0,by:1) {
                let elevation=reverse ? 180-a:a
                var s=projectile(active,elevation,power,0)
                for _ in 0..<210 {
                    s.advance(0.024,wind)
                    let d=hypot(s.x-tx,s.y-ty)+abs(preferred-a)*0.48
                    if d<best {best=d;chosen=(elevation,power)}
                    if s.y>floorY(s.x) || s.x<0 || s.x>1280 {break}
                }
            }
        }
        tanks[active].angle=chosen.0;tanks[active].power=chosen.1
        let options=settings.picks[active].filter{current.ammo[$0]>0}
        let chosenWeapon=options.randomElement() ?? 0
        tanks[active].weapon=(difficulty==0 && round%2==1) ? 0:chosenWeapon
    }
    func update(_ dt:Double) {
        guard panel == .none && phase != .over else{return}
        clock+=dt;shake=max(0,shake-18*dt)
        for i in tanks.indices {recoils[i]=max(0,recoils[i]-dt*5)}
        for i in sparks.indices {
            sparks[i].x+=sparks[i].vx*dt;sparks[i].y+=sparks[i].vy*dt;sparks[i].vy+=490*dt;sparks[i].life-=dt
        }
        sparks.removeAll{$0.life<=0}
        for i in blasts.indices {blasts[i].age+=dt};blasts.removeAll{$0.age>($0.kind==6 ? 1.08:0.52)}
        for i in labels.indices {labels[i].age+=dt;labels[i].y-=dt*34};labels.removeAll{$0.age>1.15}
        switch phase {
        case .aim,.over:break
        case .choosing:
            if settings.bots[active] {
                delay-=dt
                if delay<=0 {select(tanks.indices.filter{$0 != active}.randomElement()!)}
            }
        case .rotating:
            delay-=dt
            if delay<=0 {finishRotation()}
        case .thinking,.settle:
            delay-=dt
            if delay<=0 {if phase == .thinking {launch()} else {next()}}
        case .flying:
            elapsed+=dt*1.58
            while elapsed>=step && phase == .flying {flight();elapsed-=step}
        }
    }
}
