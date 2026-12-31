import AppKit
let dir = URL(fileURLWithPath: ".build/MarkTrail.iconset")
try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let pixels = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:pixels,pixelsHigh:pixels,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
        let factor = CGFloat(pixels)/1024
        NSGraphicsContext.current!.cgContext.scaleBy(x:factor,y:factor)
        let tile = NSBezierPath(roundedRect:NSRect(x:92,y:92,width:840,height:840),xRadius:186,yRadius:186)
        let ink = NSColor(srgbRed:0.02,green:0.28,blue:0.29,alpha:1)
        NSGradient(starting:NSColor(srgbRed:0.12,green:0.68,blue:0.58,alpha:1),ending:ink)!.draw(in:tile,angle:-70)
        NSColor.white.setFill()
        NSBezierPath(roundedRect:NSRect(x:270,y:217,width:484,height:590),xRadius:56,yRadius:56).fill()
        ink.setFill()
        for (i,w) in [160,160,320,235].enumerated() {
            NSBezierPath(roundedRect:NSRect(x:349,y:CGFloat(651-i*93),width:CGFloat(w),height:34),xRadius:17,yRadius:17).fill()
        }
        let mark = NSBezierPath()
        mark.move(to:NSPoint(x:558,y:807))
        for point in [NSPoint(x:677,y:807),NSPoint(x:677,y:544),NSPoint(x:617,y:594),NSPoint(x:558,y:544)] { mark.line(to:point) }
        mark.close()
        NSColor(srgbRed:1,green:0.66,blue:0.24,alpha:1).setFill()
        mark.fill()
        NSGraphicsContext.current = nil
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using:.png,properties:[:])!.write(to:dir.appendingPathComponent(name))
    }
}
