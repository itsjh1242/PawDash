import AppKit

enum Cat {
    static let frames = 8
    // Coordinates use a top-left origin. Each leg follows its own stride.
    static func draw(_ i: Int, ink: NSColor, eye: NSColor) {
        let bob = [0,0,1,1,1,0,0,0][i]
        let rear = [7,8,9,10,10,9,8,7][i]
        func box(_ x:Int,_ y:Int,_ w:Int,_ h:Int) {
            NSRect(x:x,y:18-y-h,width:w,height:h).fill()
        }
        func stroke(_ points: [(Int,Int)]) {
            for ((x,y),(u,v)) in zip(points,points.dropFirst()) {
                let n = max(1,abs(u-x),abs(v-y))
                for t in 0...n {
                    box(x + (u-x)*t/n,y + (v-y)*t/n,2,2)
                }
            }
        }
        ink.setFill()
        let tail = [5,4,3,2,2,3,4,5][i]
        stroke([(rear+1,8+bob),(6,7+bob),(3,tail),(1,tail+1)])
        let paws = [
            [1,12,5,14,24,14,27,12],
            [3,14,8,15,22,15,26,14],
            [6,15,12,15,18,15,23,15],
            [9,15,15,14,15,15,19,15],
            [13,15,16,13,12,14,16,15],
            [14,13,11,14,14,12,13,14],
            [10,13,6,13,19,13,16,12],
            [5,12,3,12,23,12,21,13]
        ][i]
        for j in 0..<4 {
            let x = paws[j*2], y = paws[j*2+1]
            let root = j < 2 ? rear+1+j*2 : 17+j-2
            stroke([(root,10+bob),((root+x)/2+(j<2 ? 1 : -1),y-2),(x,y)])
            box(x,y,3,2)
        }
        box(rear,7+bob,21-rear,5)
        box(rear+2,6+bob,17-rear,1)
        box(rear+1,10+bob,5,3)
        box(18,5+bob,9,6)
        box(19,4+bob,7,8)
        box(18,2+bob,1,4)
        box(18,3+bob,2,3)
        box(26,2+bob,1,4)
        box(25,3+bob,2,3)
        box(26,8+bob,2,2)
        eye.setFill()
        if eye == .clear { NSGraphicsContext.current?.cgContext.setBlendMode(.clear) }
        box(21,6+bob,1,2)
        box(25,6+bob,1,2)
    }
    static func image(_ i:Int) -> NSImage {
        let image = NSImage(size:NSSize(width:30,height:18),flipped:false) { _ in
            NSGraphicsContext.current?.cgContext.setShouldAntialias(false)
            draw(i,ink:.black,eye:.clear)
            return true
        }
        image.isTemplate = true
        return image
    }
}
