import SwiftUI
import Network

func pct(_ value: Double) -> String { String(format:"%.1f%%",value*100) }
func gb(_ value: Double) -> String { String(format:"%.1f GB",value/1e9) }
func rate(_ value:Double) -> String {
    value >= 1e6 ? String(format:"%.1f MB/s",value/1e6) : String(format:"%.1f KB/s",value/1000)
}
final class Stats: ObservableObject {
    var history = [Double]()
    var user = 0.0, system = 0.0
    var memory = [Double]()
    let ram = Double(ProcessInfo.processInfo.physicalMemory)
    var settings = false, percent = false, paused = false, login = false, approval = false
    var disk = 0.0, free = 0.0
    var up = "—", down = "—"
    let monitor = NWPathMonitor()
    var previous: (String, UInt32, UInt32, Double)?
    init() { monitor.start(queue: DispatchQueue(label:"PawDash.Network")) }
    deinit { monitor.cancel() }

    func updateMemory() {
        var m = vm_statistics64()
        var n = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.stride/4)
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_,host) }
        let result = withUnsafeMutablePointer(to:&m) {
            $0.withMemoryRebound(to:integer_t.self,capacity:Int(n)) {
                host_statistics64(host,HOST_VM_INFO64,$0,&n)
            }
        }
        if result == KERN_SUCCESS {
            memory = [max(0,Double(m.internal_page_count)-Double(m.purgeable_count)),Double(m.wire_count),Double(m.compressor_page_count)].map { $0 * Double(vm_kernel_page_size) }
        }
    }
    func updateDisk() {
        let url = FileManager.default.homeDirectoryForCurrentUser
        if let v = try? url.resourceValues(forKeys:[.volumeTotalCapacityKey,.volumeAvailableCapacityForImportantUsageKey,.volumeAvailableCapacityKey]),
           let total = v.volumeTotalCapacity, let avail = v.volumeAvailableCapacityForImportantUsage ?? v.volumeAvailableCapacity.map(Int64.init) {
            disk = Double(total)
            free = min(disk, max(0,Double(avail)))
        }
    }
    func network() {
        let path = monitor.currentPath
        var first: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&first) == 0, let head = first else { return }
        defer { freeifaddrs(head) }
        let list = sequence(first:head,next:{$0.pointee.ifa_next}).map{$0.pointee}
        let iface = path.availableInterfaces.first { path.usesInterfaceType($0.type) && $0.type != .loopback }
        guard path.status == .satisfied, let iface else {
            up = "—"; down = "—"; previous = nil
            return
        }
        let rows = list.filter {String(cString:$0.ifa_name) == iface.name}
        for row in rows {
            guard let addr = row.ifa_addr else { continue }
            if Int32(addr.pointee.sa_family) == AF_LINK {
                guard let info = row.ifa_data?.assumingMemoryBound(to:if_data.self).pointee else { continue }
                let t = ProcessInfo.processInfo.systemUptime
                if let old = previous,old.0 == iface.name,t-old.3 > 0.2 {
                    down = rate(Double(info.ifi_ibytes &- old.1)/(t-old.3))
                    up = rate(Double(info.ifi_obytes &- old.2)/(t-old.3))
                } else { down = "…"; up = "…" }
                previous = (iface.name,info.ifi_ibytes,info.ifi_obytes,t)
            }
        }
    }
    func panel(slow:Bool) {
        updateMemory()
        network()
        if slow { updateDisk() }
        objectWillChange.send()
    }
}
