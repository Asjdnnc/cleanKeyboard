import Cocoa
let out = CommandLine.arguments[1]
try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
func render(_ s: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: s, pixelsHigh: s, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let f = CGFloat(s)
    let green = NSColor(red: 0.2, green: 1, blue: 0.4, alpha: 1)
    let bg = NSRect(x: f*0.05, y: f*0.05, width: f*0.9, height: f*0.9)
    let p = NSBezierPath(roundedRect: bg, xRadius: f*0.2, yRadius: f*0.2)
    NSColor(red: 0.04, green: 0.06, blue: 0.05, alpha: 1).setFill(); p.fill()
    green.withAlphaComponent(0.6).setStroke(); p.lineWidth = f*0.012; p.stroke()
    // keyboard body
    let kb = NSRect(x: f*0.14, y: f*0.28, width: f*0.72, height: f*0.44)
    let body = NSBezierPath(roundedRect: kb, xRadius: f*0.04, yRadius: f*0.04)
    green.setStroke(); body.lineWidth = f*0.015; body.stroke()
    let rows: [[CGFloat]] = [[1,1,1,1,1,1,1,1,1,1],[1,1,1,1,1,1,1,1,1,1],[1,1,1,1,1,1,1,1,1,1]]
    let pad = f*0.035, gap = f*0.012
    let kw = (kb.width - 2*pad - 9*gap)/10
    let kh = (kb.height - 2*pad - 3*gap - f*0.07)/3
    for (r, row) in rows.enumerated() {
        for c in 0..<row.count {
            let k = NSRect(x: kb.minX+pad+CGFloat(c)*(kw+gap), y: kb.maxY-pad-kh-CGFloat(r)*(kh+gap), width: kw, height: kh)
            let kp = NSBezierPath(roundedRect: k, xRadius: f*0.01, yRadius: f*0.01)
            green.withAlphaComponent(0.18).setFill(); kp.fill()
            green.withAlphaComponent(0.8).setStroke(); kp.lineWidth = f*0.006; kp.stroke()
        }
    }
    let sp = NSRect(x: kb.minX+pad+2*(kw+gap), y: kb.minY+pad, width: 6*kw+5*gap, height: f*0.05)
    let spp = NSBezierPath(roundedRect: sp, xRadius: f*0.01, yRadius: f*0.01)
    green.withAlphaComponent(0.18).setFill(); spp.fill(); green.withAlphaComponent(0.8).setStroke(); spp.lineWidth = f*0.006; spp.stroke()
    // prompt
    let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedSystemFont(ofSize: f*0.11, weight: .bold), .foregroundColor: green]
    NSAttributedString(string: "$ _", attributes: attrs).draw(at: NSPoint(x: f*0.14, y: f*0.76))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}
for (n, s) in [("16",16),("32",32),("64",64),("128",128),("256",256),("512",512),("1024",1024)] { _ = n; _ = s }
let sizes: [(String, Int)] = [("icon_16x16",16),("icon_16x16@2x",32),("icon_32x32",32),("icon_32x32@2x",64),("icon_128x128",128),("icon_128x128@2x",256),("icon_256x256",256),("icon_256x256@2x",512),("icon_512x512",512),("icon_512x512@2x",1024)]
for (name, s) in sizes { try! render(s).write(to: URL(fileURLWithPath: "\(out)/\(name).png")) }
