import Cocoa

extension GameView:NSTextFieldDelegate {
    func controlTextDidChange(_ obj:Notification) {
        guard let field=obj.object as? NSTextField else{return}
        if field.stringValue.count>12 {field.stringValue=String(field.stringValue.prefix(12))}
        settings.names[field.tag]=field.stringValue
    }
    func saveNames(){
        for field in fields {
            let i=field.tag
            let val=String(field.stringValue.trimmingCharacters(in:.whitespacesAndNewlines).prefix(12))
            settings.names[i]=val.isEmpty ? defaultName(i):val
        }
    }
    func defaultName(_ i:Int)->String {
        settings.bots[i] ? (i==1 ? "CPU":"CPU "+String(i+1)):"Player "+String(i+1)
    }
    func syncFields(){
        if !fields.isEmpty {saveNames();window?.makeFirstResponder(self)}
        for f in fields {f.removeFromSuperview()}
        fields=[]
        guard game.panel == .setup else{return}
        for i in 0..<settings.count {
            let f=NSTextField(string:settings.names[i])
            f.tag=i;f.delegate=self;f.isBordered=false;f.drawsBackground=false;f.textColor=color(white);f.focusRingType = .none
            f.usesSingleLineMode=true;f.placeholderString=defaultName(i);f.isEditable=true;f.isSelectable=true
            f.cell?.isScrollable=true
            fields.append(f);addSubview(f)
        }
        positionFields()
    }
    func positionFields(){
        for f in fields {
            let x=60+Double(f.tag%4)*291,y=185+Double(f.tag/4)*101
            f.font=NSFont.systemFont(ofSize:zoom*17,weight:.bold)
            f.frame=CGRect(x:left+zoom*(x+58),y:top+zoom*(y+10),width:zoom*184,height:zoom*26)
        }
    }
    override func layout(){super.layout();positionFields()}
    func lobby(){
        let setup=game.panel == .setup
        box(0,0,1280,800,bg)
        box(0,0,1280,96,panelColor)
        pixel("BLAST",126,50,4,white);pixel("RIDGE",257,50,4,gold)
        for (i,title) in ["MATCH SETUP","WEAPONS"].enumerated(){
            let x=Double(755+i*258),selected=setup==(i==0)
            block(x,30,42,36,selected ? gold:edge)
            label(i==0 ? "01":"02",x+21,48,17,selected ? bg:muted)
            label(title,x+55,48,19,selected ? white:muted,0,.heavy,1)
            if selected {box(x,92,212,4,gold)}
            area(x,16,218,74,i==0 ? "edit":"loadout")
        }
        if setup {matchOptions()} else {loadout()}
    }
    func matchOptions(){
        let cfg=settings
        func tag(_ title:String,_ x:Double,_ y:Double){label(title,x,y,16,muted,0,.heavy,1.2)}
        tag("PLAYERS",60,147)
        for i in 0...6 {button(168+Double(i)*67,127,58,48,String(i+2),"count"+String(i+2),cfg.count==i+2)}
        if cfg.bots.prefix(cfg.count).contains(true) {
        tag("CPU SKILL",671,147)
        for i in 0...2 {button(798+Double(i)*144,127,134,48,["Rookie","Regular","Ace"][i],"level"+String(i),cfg.level==i)}
        } else {
            label("Local multiplayer   ·   Take turns on this Mac",1215,147,18,teams[0],1)
        }
        for i in 0..<cfg.count {
            let x=60+Double(i%4)*291,y=185+Double(i/4)*101,n=teams[i]
            block(x,y,278,93,panelColor)
            block(x+9,y+7,40,31,n)
            label("P"+String(i+1),x+29,y+22,15,bg,0.5,.heavy)
            block(x+54,y+7,215,31,bg)
            label("✎",x+254,y+22,16,muted)
            area(x+54,y+7,215,31,"name"+String(i))
            if window==nil {label(cfg.names[i],x+58,y+22,17,white,0)}
            if i>0 {
                for j in 0...1 {
                    let selected=cfg.bots[i]==(j==1),id=(j==1 ? "bot":"human")+String(i)
                    let q=x+9+Double(j*133)
                    block(q,y+48,127,36,selected ? n:(hover==id ? edge:bg))
                    label(j==0 ? "Human":"CPU",q+63,y+66,16,selected ? bg:muted)
                    area(q,y+48,127,36,id)
                }
            } else {
                image(cfg.map==5 ? "ship0":"tank0",x+16,y+48,55,33)
                label("Human  ·  Fires first",x+85,y+66,15,white,0)
            }
        }
        if cfg.count<4 {
            let x=60+Double(cfg.count*291)
            block(x,185,278,93,panelColor)
            let key="count"+String(cfg.count+1)
            label("+  Add player",x+139,231,18,hover==key ? gold:muted)
            area(x,185,278,93,key)
        }
        if cfg.count<5 {
            block(60,297,1151,67,panelColor)
            label("Choose a target each turn. The camera rotates to show the terrain between you.",635,330,18,white)
        }
        tag("PHYSICS",60,408)
        button(167,387,92,49,"Off","physics0",!cfg.physics)
        button(268,387,92,49,"On","physics1",cfg.physics)
        label(cfg.physics ? "Harder arcs, shifting wind and a shorter aim guide.":"Classic arcs, steady gravity and no wind.",388,408,19,white,0,.semibold)
        tag("BATTLEFIELD",60,477)
        label(cfg.map==5 ? "Ships  ·  Reefs can be reshaped":"Tanks  ·  Destructible hills",1214,477,16,muted,1)
        for i in scenes.indices {
            let x=60+Double(i*195),id="map"+String(i),on=cfg.map==i
            block(x,503,180,152,on ? gold:(hover==id ? muted:edge))
            box(x+4,507,172,144,panelColor)
            let ctx=NSGraphicsContext.current!.cgContext
            ctx.saveGState();ctx.clip(to:CGRect(x:x+4,y:507,width:172,height:102))
            image(scenes[i],x-48,477,276,172)
            if i==5 {image("ship0",x+59,554,62,36)}
            ctx.restoreGState()
            if on {box(x+4,609,172,42,gold)}
            label(maps[i],x+90,630,17,on ? bg:white)
            area(x,503,180,152,id)
        }
        if started {button(60,704,160,58,"Cancel","cancel")}
        else {label("Edit names above. Up to 12 characters each.",60,731,17,muted,0)}
        button(889,700,326,66,"Choose weapons  →","loadout",true)
    }
    func loadout(){
        let cfg=settings,picks=cfg.picks[editor],n=teams[editor]
        for i in 0..<cfg.count {
            let x=60+Double(i)*145,id="player"+String(i)
            block(x,110,137,58,i==editor ? teams[i]:(hover==id ? edge:panelColor))
            label("P"+String(i+1),x+68,126,13,i==editor ? bg:teams[i],0.5,.heavy)
            let text=cfg.names[i]
            let size=min(16,120/((text as NSString).size(withAttributes:[.font:NSFont.systemFont(ofSize:16,weight:.bold)]).width/16))
            label(text,x+68,148,size,i==editor ? bg:white)
            area(x,110,137,58,id)
        }
        if editor != 0 {button(570,181,170,50,"Copy Player 1","copy")}
        button(750,181,166,50,"↻  Random","random")
        label("Pick up to 5 specials. Shells are unlimited.",60,205,18,white,0)
        label("Clear",1095,205,17,hover=="clear" ? white:muted,1)
        area(1014,192,100,44,"clear")
        pixel(String(picks.count)+"/5",1174,204,3,n)
        for k in 1...15 {
            let x=60+Double((k-1)%5)*233,y=248+Double((k-1)/5)*139,id="select"+String(k)
            let on=picks.contains(k)
            block(x,y,222,128,on ? n:(hover==id ? muted:edge))
            block(x+3,y+3,216,122,on ? 0x2c2b49:panelColor)
            image("ammo"+String(k),x+9,y+8,54,47)
            label(weapons[k],x+68,y+31,19,on ? n:white,0,.heavy)
            label("×"+String(stocks[k]),x+207,y+31,14,muted,1)
            label(tips[k],x+111,y+69,15,white,0.5,.medium)
            let tag=terrainTags[k]
            label(tag,x+15,y+102,15,tag=="No crater" ? 0x85efc0:gold,0,.bold)
            if on {label("✓",x+195,y+101,23,n)}
            else {label("+",x+195,y+101,23,muted)}
            area(x,y,222,128,id)
        }
        button(60,698,153,64,"←  Setup","edit")
        button(228,698,194,64,"Random for all","randomAll")
        label(notice.isEmpty ? "Switch players above to edit each kit.":notice,640,728,16,notice.isEmpty ? muted:gold)
        button(891,698,324,64,"Start match","start",true)
    }
    func configAction(_ id:String){
        let g=game
        if !fields.isEmpty {saveNames();window?.makeFirstResponder(self)}
        notice=""
        switch id {
        case "setup":
            back=g.panel;settings=g.settings;editor=0;updatePanel(.setup)
        case "edit":updatePanel(.setup)
        case "loadout":updatePanel(.loadout)
        case "random","randomAll":
            for i in 0..<settings.count where id=="randomAll" || i==editor {
                settings.picks[i]=Array((1...15).shuffled().prefix(5))
            }
            g.sound("tick")
        case "clear":settings.picks[editor]=[]
        case "copy":settings.picks[editor]=settings.picks[0]
        case "start":
            guard g.panel == .loadout && settings.valid else{return}
            if timer != nil {UserDefaults.standard.set(try? JSONEncoder().encode(settings),forKey:"matchOptions2")}
            g.reset(settings,started ? (g.variant+1)%3:0)
            started=true;updatePanel(.none);g.sound("ready")
        default:
            let prefix=id.prefix(while:{!$0.isNumber})
            guard let i=Int(id.dropFirst(prefix.count)) else{return}
            switch prefix {
            case "target":if !g.settings.bots[g.active] {g.select(i)}
            case "count":
                if settings.count==2 && i>=3 && !settings.bots[2] {
                    if settings.bots[1] && settings.names[1]==defaultName(1) {fields[1].stringValue="Player 2"}
                    settings.bots[1]=false
                }
                settings.count=i;editor=min(editor,i-1);syncFields()
            case "bot","human":
                let replace=settings.names[i]==defaultName(i)
                settings.bots[i]=prefix=="bot"
                if replace {fields[i].stringValue=defaultName(i);settings.names[i]=defaultName(i)}
            case "name":fields[i].selectText(nil)
            case "map":settings.map=i
            case "physics":settings.physics=i==1
            case "level":settings.level=i
            case "player":editor=i
            case "select":
                if let index=settings.picks[editor].firstIndex(of:i) {settings.picks[editor].remove(at:index)}
                else if settings.picks[editor].count<5 {settings.picks[editor].append(i)}
                else {notice="Deselect one weapon to free a slot.";return}
                g.sound("tick")
            case "pick":if g.panel == .arsenal {g.pick(i);updatePanel(.none)}
            default:break
            }
        }
    }
}
