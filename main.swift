import AppKit
import Darwin
import SwiftUI
import ServiceManagement

struct CPU {
    var system = 0.0, user = 0.0
    private var previous: [UInt32]?
    mutating func sample() -> Double? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.stride / 4)
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        let status = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard status == KERN_SUCCESS else { return nil }
        let (a,b,c,d) = info.cpu_ticks
        let now = [a,b,c,d]
        defer { previous = now }
        guard let old = previous else { return nil }
        let delta = zip(now,old).map { Double($0 &- $1) }
        let total = delta.reduce(0,+)
        if total > 0 {
            system = delta[Int(CPU_STATE_SYSTEM)] / total
            user = (delta[Int(CPU_STATE_USER)] + delta[Int(CPU_STATE_NICE)]) / total
        }
        return total > 0 ? 1 - delta[Int(CPU_STATE_IDLE)] / total : nil
    }
}

final class DashboardWindow: NSPanel {
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { orderOut(nil) }
}

final class Dash: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    let images = (0..<Cat.frames).map(Cat.image)
    let stats = Stats()
    let window = DashboardWindow(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    var ticks = 0
    func windowDidResignKey(_ notification: Notification) { window.orderOut(nil) }
    @objc func toggleWindow() {
        if window.isVisible { window.orderOut(nil); return }
        guard let button = item.button, let bar = button.window, let screen = bar.screen else { return }
        stats.settings = false
        stats.previous = nil
        updateLogin()
        stats.panel(slow:true)
        let rect = bar.convertToScreen(button.convert(button.bounds,to:nil))
        let size = window.frame.size
        let x = max(screen.frame.minX+6,min(rect.midX-size.width/2,screen.frame.maxX-size.width-6))
        window.setFrameOrigin(NSPoint(x:round(x),y:rect.minY-size.height-5))
        window.makeKeyAndOrderFront(nil)
    }
    func updateLogin() {
        let status = SMAppService.mainApp.status
        stats.login = status == .enabled
        stats.approval = status == .requiresApproval
    }
    func handle(_ action:String) {
        switch action {
        case "settings": stats.settings.toggle(); updateLogin()
        case "percent": togglePercent()
        case "pause": togglePause()
        case "login": toggleLogin()
        case "quit": NSApp.terminate(nil)
        default: break
        }
        stats.objectWillChange.send()
    }
    @objc func toggleLogin() {
        do {
            let service = SMAppService.mainApp
            if service.status == .enabled { try service.unregister() }
            else if service.status != .requiresApproval { try service.register() }
            if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch {
            NSAlert(error:error).runModal()
        }
        updateLogin()
    }
    var cpu = CPU()
    var usage: Double?
    var frame = 0
    var animation: Timer?
    var monitor: Timer?
    var fps = 0
    let defaults = UserDefaults.standard
    func applicationDidFinishLaunching(_ notification: Notification) {
        let view = NSHostingView(rootView:Panel(s:stats) { [weak self] in self?.handle($0) })
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.level = .popUpMenu
        window.hidesOnDeactivate = false
        window.collectionBehavior = [.moveToActiveSpace,.fullScreenAuxiliary]
        window.delegate = self
        window.contentView = view
        window.setContentSize(view.fittingSize)
        item.button?.target = self
        item.button?.action = #selector(toggleWindow)
        item.button?.image = images[0]
        item.button?.font = .monospacedSystemFont(ofSize:12,weight:.medium)
        item.button?.setAccessibilityLabel("PawDash")
        refresh()
        monitor = timer(1) { [weak self] in self?.refresh() }
        if CommandLine.arguments.contains("--check-width") {
            guard let button = item.button, let cell = button.cell else { fatalError() }
            for value in ["…","0%","9%","10%","99%","100%"] {
                setReadout(value,show:true)
                button.window?.layoutIfNeeded()
                print(value,item.length,button.bounds.width,cell.cellSize.width,cell.imageRect(forBounds:button.bounds).origin.x,cell.titleRect(forBounds:button.bounds).width)
            }
            setReadout("",show:false)
            print("Off",item.length,button.title.isEmpty)
            NSApp.terminate(nil)
        }
        if CommandLine.arguments.contains("--check-panel") {
            toggleWindow()
            print("Panel", window.isVisible, window.frame.size)
            handle("settings")
            print("Settings",stats.settings,window.contentView!.fittingSize)
            window.orderOut(nil)
            print("Hidden",!window.isVisible)
            NSApp.terminate(nil)
        }
    }
    func timer(_ interval:Double, _ action:@escaping () -> Void) -> Timer {
        let t = Timer(timeInterval:interval,repeats:true) { _ in action() }
        t.tolerance = interval * 0.1
        RunLoop.main.add(t,forMode:.common)
        return t
    }
    @objc func togglePercent() {
        defaults.set(!defaults.bool(forKey:"percent"),forKey:"percent")
        display()
    }
    @objc func togglePause() {
        defaults.set(!defaults.bool(forKey:"paused"),forKey:"paused")
        display()
    }
    func refresh() {
        usage = cpu.sample() ?? usage
        if let usage {
            stats.history = Array((stats.history + [usage]).suffix(60))
            stats.system = cpu.system
            stats.user = cpu.user
        }
        ticks += 1
        if window.isVisible { stats.panel(slow:ticks % 10 == 0) }
        display()
    }
    func setReadout(_ value:String, show:Bool) {
        guard let button = item.button else { return }
        button.imagePosition = show ? .imageLeading : .imageOnly
        // Reserve four monospaced characters for 0% through 100%, plus a gap.
        button.title = show ? String(repeating:" ", count:max(1,5-value.count)) + value : ""
        let width: CGFloat = show ? 80 : NSStatusItem.variableLength
        if item.length != width { item.length = width }
    }
    func display() {
        let value = usage.map { "\(Int(($0*100).rounded()))%" } ?? "…"
        item.button?.toolTip = "PawDash · CPU \(value)"
        let show = defaults.bool(forKey:"percent")
        stats.percent = show
        setReadout(value, show:show)
        let stopped = defaults.bool(forKey:"paused")
        stats.paused = stopped
        let speed = stopped ? 0 : 4 + Int(((usage ?? 0)*16).rounded())
        guard speed != fps else { return }
        fps = speed
        animation?.invalidate()
        guard fps > 0 else { return }
        animation = timer(1/Double(fps)) { [weak self] in
            guard let self else { return }
            self.frame = (self.frame+1) % Cat.frames
            self.item.button?.image = self.images[self.frame]
        }
    }
}
if CommandLine.arguments.contains("--enable-login") || CommandLine.arguments.contains("--login-status") {
    let service = SMAppService.mainApp
    if CommandLine.arguments.contains("--enable-login") && service.status != .enabled {
        do { try service.register() } catch { print(error) }
    }
    print("enabled",service.status == .enabled,"approval",service.status == .requiresApproval)
} else if CommandLine.arguments.contains("--preview") {
    _ = NSApplication.shared
    let stats = Stats()
    var cpu = CPU()
    _ = cpu.sample()
    for _ in 0..<20 {
        usleep(300000)
        if let v = cpu.sample() { stats.history.append(v) }
        stats.panel(slow:true)
    }
    stats.user = cpu.user
    stats.system = cpu.system
    try MainActor.assumeIsolated {
    let renderer = ImageRenderer(content:Panel(s:stats))
    renderer.scale = 2
    if let cg = renderer.cgImage {
        try NSBitmapImageRep(cgImage:cg).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"preview.png"))
    }
    }
} else if CommandLine.arguments.contains("--test") {
    var cpu = CPU()
    _ = cpu.sample()
    // Adjacent reads can return the same cumulative CPU counters.
    var reading: Double?
    for _ in 0..<10 {
        usleep(300000)
        reading = cpu.sample()
        if reading != nil { break }
    }
    guard let value = reading, (0...1).contains(value) else { fatalError("CPU") }
    print("CPU",value)
    for i in 0..<Cat.frames {
        guard let data = Cat.image(i).tiffRepresentation, let rep = NSBitmapImageRep(data:data) else { fatalError("frame") }
        if i == 0 || i == 4 {
            for y in 0..<rep.pixelsHigh {
                print((0..<rep.pixelsWide).map { (rep.colorAt(x:$0,y:y)?.alphaComponent ?? 0) > 0.5 ? "#" : " " }.joined())
            }
        }
    }
} else {
    let app = NSApplication.shared
    let delegate = Dash()
    app.delegate = delegate
    app.run()
}
