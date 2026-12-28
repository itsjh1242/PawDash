import AppKit
@main struct Icon {
    static func main() throws {
        var body = Data()
        var codes = ["icp4","ic11","icp5","ic12","ic07","ic13","ic08","ic14","ic09","ic10"].makeIterator()
        func chunk(_ name:String, _ data:Data) -> Data {
            var n = UInt32(data.count+8).bigEndian
            return Data(name.utf8) + Data(bytes:&n,count:4) + data
        }
        for s in [16,32,128,256,512] {
            for scale in 1...2 {
                let n = s*scale
                let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
                let c = NSGraphicsContext.current!.cgContext
                c.scaleBy(x:CGFloat(n)/40,y:CGFloat(n)/40)
                let path = NSBezierPath(roundedRect:NSRect(x:3,y:3,width:34,height:34),xRadius:8,yRadius:8)
                NSGradient(starting:NSColor(srgbRed:1,green:0.52,blue:0.24,alpha:1),ending:NSColor(srgbRed:1,green:0.83,blue:0.38,alpha:1))!.draw(in:path,angle:90)
                c.translateBy(x:5,y:11)
                Cat.draw(0,ink:NSColor(srgbRed:0.14,green:0.10,blue:0.19,alpha:1),eye:.white)
                NSGraphicsContext.restoreGraphicsState()
                body += chunk(codes.next()!,bitmap.representation(using:.png,properties:[:])!)
            }
        }
        try chunk("icns",body).write(to:URL(fileURLWithPath:"PawDash.app/Contents/Resources/PawDash.icns"))
    }
}
