import SwiftUI
import AppKit

let side = 1024.0
let space = CGColorSpace(name: CGColorSpace.displayP3)!
func tone(_ hex: UInt32, _ alpha: Double = 1) -> CGColor { CGColor(colorSpace: space, components: [Double(hex >> 16 & 255) / 255, Double(hex >> 8 & 255) / 255, Double(hex & 255) / 255, alpha])! }
func blend(_ a: CGColor, _ b: CGColor) -> CGGradient { CGGradient(colorsSpace: space, colors: [a, b] as CFArray, locations: [0, 1])! }

func paint(_ px: Int) -> CGImage {
    let c = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: Double(px) / side, y: Double(px) / side)
    c.interpolationQuality = .high
    let plate = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = RoundedRectangle(cornerRadius: 185.4, style: .continuous).path(in: plate).cgPath
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -10 * Double(px) / side), blur: 24 * Double(px) / side, color: tone(0x000000, 0.35))
    c.addPath(shape); c.setFillColor(tone(0x14090D)); c.fillPath()
    c.restoreGState()
    c.saveGState()
    c.addPath(shape); c.clip()
    c.drawLinearGradient(blend(tone(0x3A0D18), tone(0x12070B)), start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
    c.drawRadialGradient(blend(tone(0xE0203C, 0.55), tone(0xE0203C, 0)), startCenter: CGPoint(x: 512, y: 512), startRadius: 150, endCenter: CGPoint(x: 512, y: 512), endRadius: 470, options: [])
    let mid = CGPoint(x: 512, y: 512)
    func ring(_ r: Double) -> CGRect { CGRect(x: mid.x - r, y: mid.y - r, width: r * 2, height: r * 2) }
    let r = 330.0, rim = 54.0
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -8 * Double(px) / side), blur: 36 * Double(px) / side, color: tone(0x000000, 0.5))
    c.setFillColor(tone(0xFFFFFF)); c.fillEllipse(in: ring(r))
    c.restoreGState()
    c.saveGState()
    c.addEllipse(in: ring(r - rim)); c.clip()
    c.drawLinearGradient(blend(tone(0xFF4058), tone(0xCF0D2B)), start: CGPoint(x: 512, y: 512 + r), end: CGPoint(x: 512, y: 512 - r), options: [])
    c.restoreGState()
    let k = 1.44
    func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: 512 + x * k, y: 502 + y * k) }
    let drop = CGMutablePath()
    drop.move(to: p(0, 158))
    drop.addCurve(to: p(98, -34), control1: p(26, 96), control2: p(98, 36))
    drop.addCurve(to: p(0, -132), control1: p(98, -90), control2: p(54, -132))
    drop.addCurve(to: p(-98, -34), control1: p(-54, -132), control2: p(-98, -90))
    drop.addCurve(to: p(0, 158), control1: p(-98, 36), control2: p(-26, 96))
    drop.closeSubpath()
    c.addPath(drop); c.setFillColor(tone(0xFFFFFF)); c.fillPath()
    c.restoreGState()
    return c.makeImage()!
}

func save(_ image: CGImage, _ path: String) { try! NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path)) }
let set = CommandLine.arguments[1]
for s in [16, 32, 128, 256, 512] {
    save(paint(s), "\(set)/icon_\(s)x\(s).png")
    if s < 512 { save(paint(s * 2), "\(set)/icon_\(s)x\(s)@2x.png") }
}

func flat(_ px: Int) -> CGImage {
    let c = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: px * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let grown = Double(px) * side / 840
    c.interpolationQuality = .high
    c.draw(paint(Int(grown.rounded(.up))), in: CGRect(x: (Double(px) - grown) / 2, y: (Double(px) - grown) / 2, width: grown, height: grown))
    return c.makeImage()!
}

struct Bytes {
    var data = Data()
    mutating func two(_ v: Int) { withUnsafeBytes(of: UInt16(v).littleEndian) { data.append(contentsOf: $0) } }
    mutating func four(_ v: Int) { withUnsafeBytes(of: UInt32(v).littleEndian) { data.append(contentsOf: $0) } }
}

func bitmap(_ image: CGImage) -> Data {
    let n = image.width, rows = image.dataProvider!.data! as Data
    var b = Bytes()
    b.four(40); b.four(n); b.four(n * 2); b.two(1); b.two(32)
    for _ in 0..<6 { b.four(0) }
    for y in (0..<n).reversed() {
        for x in 0..<n {
            let i = y * image.bytesPerRow + x * 4, a = Int(rows[i + 3])
            for k in [2, 1, 0] { b.data.append(UInt8(a == 0 ? 0 : min(255, Int(rows[i + k]) * 255 / a))) }
            b.data.append(UInt8(a))
        }
    }
    b.data.append(Data(count: (n + 31) / 32 * 4 * n))
    return b.data
}

if CommandLine.arguments.count > 2 {
    let pc = CommandLine.arguments[2]
    save(flat(256), "\(pc)/icon.png")
    let sizes = [16, 24, 32, 48, 256]
    let bodies = sizes.map { $0 == 256 ? try! Data(contentsOf: URL(fileURLWithPath: "\(pc)/icon.png")) : bitmap(flat($0)) }
    var ico = Bytes()
    ico.two(0); ico.two(1); ico.two(sizes.count)
    var at = 6 + 16 * sizes.count
    for (n, body) in zip(sizes, bodies) {
        ico.data.append(contentsOf: [UInt8(n & 255), UInt8(n & 255), 0, 0])
        ico.two(1); ico.two(32); ico.four(body.count); ico.four(at)
        at += body.count
    }
    for body in bodies { ico.data.append(body) }
    try! ico.data.write(to: URL(fileURLWithPath: "\(pc)/icon.ico"))
}
