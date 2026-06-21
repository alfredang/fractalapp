import AppKit
import Foundation

// Renders a real, colorful Julia-set app icon (1024×1024, no alpha — App Store safe).
let px = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "/tmp/AppIcon-1024.png"

func cosPalette(_ t: Double) -> (Double, Double, Double) {
    let a = (0.55, 0.45, 0.55), b = (0.45, 0.45, 0.45)
    let c = (1.0, 1.0, 1.0), d = (0.05, 0.35, 0.65)
    func ch(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
        max(0, min(1, a + b * cos(6.28318530718 * (c * t + d))))
    }
    return (ch(a.0,b.0,c.0,d.0), ch(a.1,b.1,c.1,d.1), ch(a.2,b.2,c.2,d.2))
}

var data = [UInt8](repeating: 0, count: px * px * 3)
let cx = -0.8, cy = 0.156           // Julia seed point
let span = 1.6
let maxIter = 300

for y in 0..<px {
    for x in 0..<px {
        let zx0 = (Double(x) / Double(px) * 2 - 1) * span
        let zy0 = (Double(y) / Double(px) * 2 - 1) * span
        var zx = zx0, zy = zy0
        var i = 0
        let escape = 64.0
        while i < maxIter {
            let xt = zx * zx - zy * zy + cx
            zy = 2 * zx * zy + cy
            zx = xt
            if zx*zx + zy*zy > escape*escape { break }
            i += 1
        }
        var r = 0.04, g = 0.02, b = 0.10           // interior: deep violet
        if i < maxIter {
            let mag = max((zx*zx + zy*zy).squareRoot(), 1.0001)
            let nu = log(log(mag) / log(escape)) / log(2.0)
            let smooth = Double(i) + 1.0 - nu
            let t = smooth * 0.022 + 0.08
            let col = cosPalette(t)
            r = col.0; g = col.1; b = col.2
        }
        // filmic-ish lift
        func tone(_ v: Double) -> UInt8 { UInt8(max(0, min(255, pow(v / (v + 0.85), 0.85) * 255))) }
        let o = (y * px + x) * 3
        data[o] = tone(r); data[o+1] = tone(g); data[o+2] = tone(b)
    }
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
    bitsPerSample: 8, samplesPerPixel: 3, hasAlpha: false, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: px * 3, bitsPerPixel: 24)!
memcpy(rep.bitmapData!, &data, data.count)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
