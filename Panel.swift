import SwiftUI

struct Panel: View {
    @ObservedObject var s: Stats
    var action: (String)->Void = { _ in }
    let green = Color(red:0.55,green:0.87,blue:0.63)
    let muted = Color(red:0.67,green:0.7,blue:0.74)
    let ink = Color(red:0.9,green:0.92,blue:0.94)
    private let rowHeight: CGFloat = 52
    private let usageHeight: CGFloat = 68
    private let labelWidth: CGFloat = 64
    var rule: some View { Rectangle().fill(Color.white.opacity(0.09)).frame(height:0.5) }
    func row(_ name:String,_ info:String,_ value:String) -> some View {
        HStack(spacing:0) {
            Text(name).bold().foregroundColor(green).frame(width:labelWidth,alignment:.leading)
            Text(info).foregroundColor(muted)
            Spacer(minLength:5)
            Text(value)
        }
    }
    func usageRow(_ name:String,_ info:String,_ ratio:Double?) -> some View {
        VStack(spacing:12) {
            row(name,ratio == nil ? "—" : info,ratio.map(pct) ?? "—")
            GeometryReader { geo in
                ZStack(alignment:.leading) {
                    Rectangle().fill(ink.opacity(0.16))
                    Rectangle().fill(green).frame(width:geo.size.width * min(1,max(0,ratio ?? 0)))
                }.clipShape(RoundedRectangle(cornerRadius:2))
            }.frame(height:4)
        }.frame(height:usageHeight)
    }
    func control(_ text:String,_ key:String,_ state:Bool? = nil) -> some View {
        Button {
            action(key)
        } label: {
            HStack {
                Text(text)
                Spacer()
                if let state { Text(state ? "ON" : "OFF").foregroundColor(state ? green : muted) }
            }.frame(height:(rowHeight + usageHeight) / 2).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    var body:some View {
        let ram = s.memory.reduce(0,+)
        let disk = s.disk > 0 ? 1-s.free/s.disk : nil
        VStack(spacing:0) {
            if s.settings {
                control("Show CPU in menu bar","percent",s.percent)
                rule
                control("Animate cat","pause",!s.paused)
                rule
                control(s.approval ? "Approve in System Settings…" : "Launch at login","login",s.login)
                rule
                control("Quit PawDash","quit")

            } else {
                HStack(spacing:0) {
                    Text("CPU").bold().foregroundColor(green).frame(width:labelWidth,alignment:.leading)
                    Canvas { ctx,size in
                        let w = size.width/60
                        for i in 0..<60 {
                            let j = s.history.count-60+i
                            let h = j < 0 ? 1 : max(2,CGFloat(s.history[j])*size.height)
                            let rect = CGRect(x:CGFloat(i)*w,y:size.height-h,width:w-1,height:h)
                            ctx.fill(Path(rect),with:.color(j < 0 ? muted.opacity(0.4) : green))
                        }
                    }.frame(height:26).help("CPU usage over the last 60 seconds")
                    Text(s.history.last.map(pct) ?? "—").frame(width:76,alignment:.trailing)
                }.frame(height:rowHeight)
                rule
                usageRow("MEM",String(format:"%.1f / %.0f GB",ram/1073741824,s.ram/1073741824),
                         s.memory.isEmpty ? nil : ram/s.ram)
                    .help("Percentage of memory used")
                rule
                usageRow("DISK",gb(s.free)+" free",disk)
                    .help("Percentage of storage used")
                rule
                row("NET","↓ "+s.down,"↑ "+s.up).frame(height:rowHeight)
            }
            rule
            HStack {
                Spacer()
                Button(s.settings ? "Done" : "Settings") { action("settings") }
                    .buttonStyle(.plain).foregroundColor(muted).font(.custom("Menlo",size:12))
            }.frame(height:40)
        }
        .font(.custom("Menlo",size:13)).foregroundColor(ink)
        .lineLimit(1).minimumScaleFactor(0.78)
        .padding(.horizontal,22).padding(.vertical,6).frame(width:360)
        .background(Color(red:0.065,green:0.075,blue:0.085))
        .clipShape(RoundedRectangle(cornerRadius:12))
    }
}
