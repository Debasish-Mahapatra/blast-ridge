import Foundation

extension Point {
    static func +(l:Point,r:Point)->Point {Point(l.x+r.x,l.y+r.y)}
    static func -(l:Point,r:Point)->Point {Point(l.x-r.x,l.y-r.y)}
    static func *(l:Point,r:Double)->Point {Point(l.x*r,l.y*r)}
    var length:Double {hypot(x,y)}
    func dot(_ v:Point)->Double {x*v.x+y*v.y}
    var normal:Point {Point(-y,x)}
}

// Y values are screen heights, so raising the surface subtracts from a sample.
final class Arena {
    let stride=513
    var heights=[Double](),baseline=[Double]()
    var revision=0
    func build(_ map:Int,_ variant:Int,_ places:[Point]) {
        let side=stride
        heights=Array(repeating:0,count:side*side)
        let peaks=[Point(214,-37),Point(-235,0),Point(25,260),Point(-26,-254)]
        for j in 0..<side {
            let y=Double(j*4-1024)
            for i in 0..<side {
                let x=Double(i*4-1024),p=Point(x,y),r=hypot(x,y)
                let ripple=sin(x*0.043+y*0.023)*4+cos(x*0.09-y*0.06)*2+sin(x*0.194+y*0.13)*1.5
                let slopes=23*sin(x/115+y/136)+17*cos(x/72-y/102)+9*cos(r/27)
                let ring=exp(-pow((r-445)/125,2))
                var value=510+slopes+15*sin(y/70)-63*ring+ripple
                if variant==1 {value-=105*exp(-r*r/51000)}
                if variant==2 {value+=42*sin(x/162)-60*exp(-pow((r-240)/80,2))}
                if map==5 {
                    value=516
                    for peak in peaks {
                        let d=(peak-p).length
                        if d<96 {value=min(value,516-(1-d/96)*(72+Double(variant)*16+ripple))}
                    }
                } else if abs(r-446)<96 {
                    for (k,place) in places.enumerated() {
                        let d=(place-p).length
                        if d<94 {
                            let t=clamp((d-42)/52,0,1),flat=Double(426+(k*24+variant*27)%77)
                            value=flat+(value-flat)*t*t*(3-2*t)
                        }
                    }
                }
                heights[j*side+i]=clamp(value,302,592)
            }
        }
        baseline=heights;revision+=1
    }
    @inline(__always) func height(_ p:Point,_ pristine:Bool=false)->Double {
        let x=clamp(256+p.x*0.25,0,511.9999),y=clamp(256+p.y*0.25,0,511.9999)
        let i=Int(x),j=Int(y),dx=x-Double(i),dy=y-Double(j),k=j*stride+i
        let b=pristine ? baseline:heights
        return ((1-dx)*b[k]+dx*b[k+1])*(1-dy)+((1-dx)*b[k+stride]+dx*b[k+stride+1])*dy
    }
    func deform(_ p:Point,_ y:Double,_ k:Int,_ axis:Point,_ radius:Double,_ base:Double) {
        let r=k>=13 ? 156:radius
        let xi=Int((p.x+1024)/4),yi=Int((p.y+1024)/4),reach=Int(r/4)+2
        var moved=0.0,total=0.0,fill=[(Int,Double)]()
        guard xi+reach>=0 && yi+reach>=0 && xi-reach<stride && yi-reach<stride else{return}
        for j in max(0,yi-reach)...min(stride-1,yi+reach) {
            for i in max(0,xi-reach)...min(stride-1,xi+reach) {
                let index=j*stride+i,delta=Point(Double(i*4-1024),Double(j*4-1024))-p
                if k==14 {
                    let taken=min(max(0,base-heights[index]),max(0,1-(delta+axis*42).length/68)*54)
                    heights[index]+=taken;moved+=taken
                    let weight=max(0,1-(delta-axis*65).length/54)
                    if weight>0 {total+=weight;fill.append((index,weight))}
                } else if k>=13 {
                    let w=max(0,1-delta.length/(k==15 ? 84:110))
                    heights[index]=max(262,heights[index]-w*(k==15 ? 108:45))
                } else {
                    let h2=r*r-delta.dot(delta)
                    if h2>0 && heights[index]>=y-sqrt(h2)-4 {
                        heights[index]=min(base,max(heights[index],y+sqrt(h2)))
                    }
                }
            }
        }
        for (i,w) in fill {heights[i]=max(262,heights[i]-w*moved/total)}
        revision+=1
    }
}

extension Match {
    var rotationDuration:Double {0.96}
    var origin:Point {center-axis*640}
    func location(_ x:Double)->Point {center+axis*(x-640)}
    func range(_ i:Int)->Double {(tanks[i].place-current.place).length}
    func lateral(_ i:Int)->Double {(tanks[i].place-center).dot(axis.normal)}
    func visible(_ i:Int)->Bool {i==active || i==target || abs(lateral(i))<=34}
    func refreshSlice(){
        for i in tanks.indices {
            let x=640+(tanks[i].place-center).dot(axis)
            tanks[i].x=x
        }
        ground=(0..<640).map{arena.height(location(Double(2*$0)))}
        original=(0..<640).map{arena.height(location(Double(2*$0)),true)}
        dirty=true
    }
    func beginTurn(){
        phase = .choosing;target = -1;delay=0.83
        labels=[];sparks=[];blasts=[]
        if !settings.bots[active] {sound("ready")}
    }
    func select(_ i:Int){
        guard phase == .choosing,panel == .none,tanks.indices.contains(i),i != active else{return}
        let d=tanks[i].place-current.place
        target=i;axis=d*(1/d.length);center=(current.place+tanks[i].place)*0.5
        refreshSlice()
        if round==1 && !hasAimed[active] {
            tanks[active].power=roundPower(d.length)
        }
        phase = .rotating;delay=rotationDuration;sound("tick")
    }
    func roundPower(_ distance:Double)->Double {clamp(((physics ? 71.0:68.0)*sqrt(distance/892)).rounded(),20,96)}
    func retarget(){
        if canAim {beginTurn()}
    }
    func finishRotation(){
        if settings.bots[active] {phase = .thinking;delay=0.94;plan()}
        else {phase = .aim}
    }
}
