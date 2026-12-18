import Cocoa
final class Controller:NSObject,NSApplicationDelegate,NSWindowDelegate {
    var window:NSWindow!
    var gameView:GameView!
    func applicationDidFinishLaunching(_ notification:Notification) {
        let menu=NSMenu()
        let main=NSMenuItem();menu.addItem(main);let file=NSMenu(title:"Blast Ridge");main.submenu=file
        file.addItem(withTitle:"New Match…",action:#selector(setup),keyEquivalent:"n").target=self
        file.addItem(withTitle:"How to Play",action:#selector(help),keyEquivalent:"/").target=self
        file.addItem(NSMenuItem.separator())
        file.addItem(withTitle:"Hide Blast Ridge",action:#selector(NSApplication.hide(_:)),keyEquivalent:"h")
        file.addItem(withTitle:"Quit Blast Ridge",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        let edit=NSMenuItem();menu.addItem(edit);let actions=NSMenu(title:"Edit");edit.submenu=actions
        for (title,key,action) in [("Cut","x","cut:"),("Copy","c","copy:"),("Paste","v","paste:"),("Select All","a","selectAll:")] {
            actions.addItem(withTitle:title,action:NSSelectorFromString(action),keyEquivalent:key)
        }
        let v=NSMenuItem();menu.addItem(v);let view=NSMenu(title:"View");v.submenu=view
        let item=view.addItem(withTitle:"Enter Full Screen",action:#selector(NSWindow.toggleFullScreen(_:)),keyEquivalent:"f")
        item.keyEquivalentModifierMask=[.control,.command]
        NSApp.mainMenu=menu
        let screen=NSScreen.main!.visibleFrame
        let w=floor(min(1440,screen.width*0.94,(screen.height-74)*1.6))
        let r=NSRect(x:0,y:0,width:w,height:w/1.6)
        window=NSWindow(contentRect:r,styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
        window.title="Blast Ridge";window.appearance=NSAppearance(named:.darkAqua)
        window.contentMinSize=NSSize(width:800,height:500);window.contentAspectRatio=NSSize(width:16,height:10)
        window.collectionBehavior=[.fullScreenPrimary];window.acceptsMouseMovedEvents=true;window.delegate=self
        gameView=GameView(frame:r);window.contentView=gameView
        gameView.start();window.center();window.makeKeyAndOrderFront(nil);window.makeFirstResponder(gameView)
        NSApp.activate(ignoringOtherApps:true)
    }
    @objc func setup(){if gameView.game.panel == .loadout {gameView.act("edit")} else if gameView.game.panel != .setup {gameView.updatePanel(.none);gameView.act("setup")}}
    @objc func help(){if gameView.game.panel != .help {gameView.helpReturn=gameView.game.panel;gameView.updatePanel(.help)}}
    func windowDidResignKey(_ notification:Notification){
        gameView?.keys=[];gameView?.drag=""
        if let v=gameView,v.game.panel == .none,v.game.phase != .aim,v.game.phase != .over {v.updatePanel(.pause)}
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {true}
}
let app=NSApplication.shared
if CommandLine.arguments.contains("--test") {runTests();exit(0)}
let controller=Controller()
app.setActivationPolicy(.regular);app.delegate=controller;app.run()
