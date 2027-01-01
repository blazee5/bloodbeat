import AppKit
import Metal

let args = CommandLine.arguments
guard args.count == 2 else { fatalError("blood-skin.swift <folder to draw into>") }
let out = args[1]
let host = try! String(contentsOfFile: "host/host_mac.m", encoding: .utf8).components(separatedBy: "\n")

func swapped(_ text: String, _ pairs: [(String, String)]) -> String {
    var t = text
    for (old, new) in pairs {
        if t.components(separatedBy: old).count != 2 { fatalError("the blood in host_mac.m has changed, this is not there once: \(old)") }
        t = t.replacingOccurrences(of: old, with: new)
    }
    return t
}

guard let first = host.firstIndex(where: { $0.hasPrefix("\"static float speck(") }), let drop = host.firstIndex(where: { $0.hasPrefix("\"static float4 gore(") }), let end = host[drop...].firstIndex(of: "\"}\\n\"") else { fatalError("no blood in host_mac.m") }
func plain(_ range: ClosedRange<Int>) -> String { host[range].map { String($0.dropFirst().dropLast(3)) }.joined(separator: "\n") }
let gore = plain(first...end)
let name = "static float4 gore(", done = "  return over(float4(saturate(c), ink.a), cover);"
let pane = "  c = mix(c, float3(1.0, 0.97, 0.96), 0.94 * (1.0 - smoothstep(0.0, 0.055, max(pane.x, pane.y))));", shine = "  c += float3(1.0, 0.62, 0.6) * arc * 0.5;"
let matte = swapped(plain(drop...end), [(name, "static float4 matte("), (pane, ""), (shine, "")])
let gloss = swapped(plain(drop...end), [(name, "static float4 gloss("), (pane, ""), (shine, ""), (done, """
  float w = 0.94 * (1.0 - smoothstep(0.0, 0.055, max(pane.x, pane.y)));
  return over(float4(mix(float3(1.0, 0.62, 0.6), float3(1.0, 0.97, 0.96), w / max(w + arc * 0.5, 1e-4)), max(w, arc * 0.5)), cover);
""")])

enum Shape: Int32, CaseIterable { case blood, dull, shiny, disc, ring, glow, slab, shade, arcs, pool, splash, flare }
let source = """
#include <metal_stdlib>
using namespace metal;
enum { \(Shape.allCases.map { "\($0)".uppercased() }.joined(separator: ", ")) };
struct U { float4 p, ink, rim; float2 room, at; int shape; float scale; };
struct V { float4 at [[position]]; };
vertex V whole(uint i [[vertex_id]]) { V v; v.at = float4(i == 1 ? 3 : -1, i == 2 ? -3 : 1, 0, 1); return v; }
static float4 over(float4 c, float a) { a *= c.a; return float4(c.rgb * a, a); }
\(gore)
\(matte)
\(gloss)
static float box(float2 at, float2 b, float r) { float2 k = abs(at) - b + r; return min(max(k.x, k.y), 0.0) + length(max(k, 0.0)) - r; }
static float4 pool(float2 at, constant U &u, float px) {
  px *= 1.6;
  float x = (at.x + u.room.x * 0.5) * 1.6, y = (u.room.y * 0.5 - at.y) * 1.6, lane = x / 72.0, turn = u.p.x * 6.2831853, line = 110.4;
  float late = line - 2.0 + sin(lane * 1.6 + turn) * 1.7 + sin(lane * 3.7 - turn + 2.0), soon = line - 8.0 + sin(lane * 1.6 + turn) * 1.7 + sin(lane * 3.7 - turn);
  float4 back = over(u.rim, saturate(0.5 + (late - y) / px)), front = over(u.ink, saturate(0.5 + (soon - y) / px)), c = front + back * (1.0 - front.a);
  float white = saturate(0.5 + (line - y) / px) * saturate(0.5 + (y - line + 2.5) / px);
  return float4(white) + c * (1.0 - white);
}
static float4 one(float2 at, constant U &u, float px) {
  float d = length(at);
  float4 p = float4(u.p.xyz, 0.0);
  switch (u.shape) {
    case BLOOD: return gore(at, p, u.p.w, u.ink, px);
    case DULL: return matte(at, p, u.p.w, u.ink, px);
    case SHINY: return gloss(at, p, u.p.w, u.ink, px);
    case DISC: return over(u.ink, saturate(0.5 - (d - u.p.x) / px));
    case RING: return over(u.ink, saturate(0.5 - (abs(d - u.p.x + u.p.y * 0.5) - u.p.y * 0.5) / px));
    case GLOW: return over(u.ink, smoothstep(0.0, 1.0, 1.0 - (d - u.p.x) / u.p.y));
    case SLAB: return over(u.ink, saturate(0.5 - box(at, u.p.xy, u.p.z) / px));
    case SHADE: return over(u.ink, u.p.x * saturate((at.y + u.room.y * 0.5) / u.room.y));
    case ARCS: { float side = abs(fract(fract(atan2(at.y, at.x) / 6.2831853 + 1.0) * 3.0) - 0.5) - u.p.z * 0.5; return over(u.ink, saturate(0.5 - (abs(d - u.p.x) - u.p.y * 0.5) / px) * saturate(0.5 - side * d * 2.0943951 / px)); }
    case POOL: return pool(at, u, px);
    case SPLASH: return gore(at, p, u.p.w, u.ink, px) * (1.0 - smoothstep(-6.0, 0.0, at.y));
    case FLARE: { float k = saturate(1.0 - d / u.p.x); return over(u.ink, k * k * (1.0 - smoothstep(-2.0, 0.0, at.y))); }
  }
  return 0.0;
}
fragment float4 paint(V v [[stage_in]], constant U &u [[buffer(0)]]) {
  float4 c = 0.0;
  for (int i = 0; i < 16; i++) { float2 s = (float2(i % 4, i / 4) + 0.5) / 4.0 - 0.5; c += one((v.at.xy + s) / u.scale - u.room * 0.5 - u.at, u, 0.5 / u.scale); }
  return c / 16.0;
}
"""

typealias Ink = SIMD4<Float>
struct U { var p = Ink(), ink = Ink(), rim = Ink(), room = SIMD2<Float>(), at = SIMD2<Float>(), shape: Int32 = 0, scale: Float = 1 }
let dev = MTLCreateSystemDefaultDevice()!, queue = dev.makeCommandQueue()!, lib = try! dev.makeLibrary(source: source, options: nil)
let pipe: MTLRenderPipelineState = {
    let d = MTLRenderPipelineDescriptor(), c = d.colorAttachments[0]!
    d.vertexFunction = lib.makeFunction(name: "whole")
    d.fragmentFunction = lib.makeFunction(name: "paint")
    c.pixelFormat = .rgba16Float
    c.isBlendingEnabled = true
    c.sourceRGBBlendFactor = .one
    c.sourceAlphaBlendFactor = .one
    c.destinationRGBBlendFactor = .oneMinusSourceAlpha
    c.destinationAlphaBlendFactor = .oneMinusSourceAlpha
    return try! dev.makeRenderPipelineState(descriptor: d)
}()

func tone(_ hex: UInt32, _ alpha: Float = 1) -> Ink { Ink(Float(hex >> 16 & 255) / 255, Float(hex >> 8 & 255) / 255, Float(hex & 255) / 255, alpha) }
func font(_ file: String) -> CGFont { CGFont(CGDataProvider(url: URL(fileURLWithPath: "host/pc/montserrat-\(file).ttf") as CFURL)!)! }
let heavy = font("heavy"), semibold = font("semibold")

enum Layer { case shape(U), text(String, CGFont, Double, Ink, x: Double, y: Double), arrow(Double), art((CGContext) -> Void) }
func shape(_ s: Shape, _ p: Ink, _ ink: Ink, x: Float = 0, y: Float = 0, rim: Ink = Ink()) -> Layer { .shape(U(p: p, ink: ink, rim: rim, at: SIMD2(x, y), shape: s.rawValue)) }
func blood(_ r: Float, _ ink: Ink, part: Float = 0, seed: Float = 0, y: Float = 0, as s: Shape = .blood) -> Layer { shape(s, Ink(r, part, seed, 2.2), ink, y: y) }
func disc(_ r: Float, _ ink: Ink) -> Layer { shape(.disc, Ink(r, 0, 0, 0), ink) }
func ring(_ r: Float, _ wide: Float, _ ink: Ink) -> Layer { shape(.ring, Ink(r, wide, 0, 0), ink) }
func glow(_ r: Float, _ fades: Float, _ ink: Ink) -> Layer { shape(.glow, Ink(r, fades, 0, 0), ink) }
func slab(_ w: Float, _ h: Float, _ round: Float, _ ink: Ink, x: Float = 0, y: Float = 0) -> Layer { shape(.slab, Ink(w / 2, h / 2, round, 0), ink, x: x, y: y) }
func text(_ s: String, _ size: Double, _ ink: Ink, _ font: CGFont = heavy, x: Double = 0, y: Double = 0) -> Layer { .text(s, font, size, ink, x: x, y: y) }

func write(_ name: String, _ w: Int, _ h: Int, _ scale: Int, _ layers: [Layer], whole: Bool = false) {
    let (pw, ph) = (w * scale, h * scale)
    let look = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba16Float, width: pw, height: ph, mipmapped: false)
    look.usage = .renderTarget
    look.storageMode = .shared
    let t = dev.makeTexture(descriptor: look)!, b = queue.makeCommandBuffer()!, d = MTLRenderPassDescriptor()
    d.colorAttachments[0].texture = t
    d.colorAttachments[0].loadAction = .clear
    d.colorAttachments[0].storeAction = .store
    d.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
    let e = b.makeRenderCommandEncoder(descriptor: d)!
    e.setRenderPipelineState(pipe)
    for case .shape(var u) in layers {
        u.room = SIMD2(Float(w), Float(h))
        u.scale = Float(scale)
        e.setFragmentBytes(&u, length: MemoryLayout<U>.stride, index: 0)
        e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
    }
    e.endEncoding()
    b.commit()
    b.waitUntilCompleted()
    if b.status != .completed { fatalError("\(name): \(String(describing: b.error))") }
    var deep = [Float16](repeating: 0, count: pw * ph * 4)
    deep.withUnsafeMutableBytes { t.getBytes($0.baseAddress!, bytesPerRow: pw * 8, from: MTLRegionMake2D(0, 0, pw, ph), mipmapLevel: 0) }
    func seen(_ x: Int, _ y: Int) -> Bool { deep[(y * pw + x) * 4 + 3] > 0.02 }
    if whole && ((0..<pw).contains { seen($0, 0) || seen($0, ph - 1) } || (0..<ph).contains { seen(0, $0) || seen(pw - 1, $0) }) { fatalError("\(name) is cut by its edge") }
    var bytes = deep.map { UInt8(min(max(Float($0) * 255 + 0.5, 0), 255)) }
    bytes.withUnsafeMutableBytes { raw in
        let c = CGContext(data: raw.baseAddress!, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: pw * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.translateBy(x: Double(pw) / 2, y: Double(ph) / 2)
        c.scaleBy(x: Double(scale), y: Double(scale))
        for l in layers {
            switch l {
            case .shape: continue
            case .text(let s, let font, let size, let ink, let x, let y):
                let face = CTFontCreateWithGraphicsFont(font, size, nil, nil)
                let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: face, .foregroundColor: NSColor(srgbRed: Double(ink.x), green: Double(ink.y), blue: Double(ink.z), alpha: Double(ink.w))]))
                c.textPosition = CGPoint(x: x - CTLineGetTypographicBounds(line, nil, nil, nil) / 2, y: -y - CTFontGetCapHeight(face) / 2)
                CTLineDraw(line, c)
            case .arrow(let r):
                c.setStrokeColor(.white)
                c.setLineWidth(r * 0.4)
                c.setLineCap(.round)
                c.setLineJoin(.round)
                c.addLines(between: [CGPoint(x: -r * 0.42, y: r * 0.85), CGPoint(x: r * 0.48, y: 0), CGPoint(x: -r * 0.42, y: -r * 0.85)])
                c.strokePath()
            case .art(let paint):
                c.saveGState()
                c.scaleBy(x: 1, y: -1)
                paint(c)
                c.restoreGState()
            }
        }
        let path = URL(fileURLWithPath: "\(out)/\(name)\(scale == 2 ? "@2x" : "").png")
        try! FileManager.default.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
        let o = CGImageDestinationCreateWithURL(path as CFURL, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(o, c.makeImage()!, nil)
        if !CGImageDestinationFinalize(o) { fatalError("cannot write \(path.path)") }
    }
}
func draw(_ name: String, _ w: Int, _ h: Int, _ layers: [Layer], whole: Bool = false) { for scale in [1, 2] { autoreleasepool { write(name, w, h, scale, layers, whole: whole) } } }
func blank(_ names: String...) { for n in names { write(n, 1, 1, 1, []) } }

let white = tone(0xFFFFFF), dark = tone(0x101014), red = tone(0xE3142E), bright = tone(0xFF4148), deep = tone(0x8A0A20), clot = tone(0x4A0712), ground = tone(0x070607)
let r: Float = 59, ball = r * 0.82

draw("hitcircle", 160, 160, [disc(r - 1, dark), blood(ball, white, as: .dull)])
draw("hitcircleoverlay", 160, 160, [ring(r, r * 0.1, white), blood(ball, white, as: .shiny)])
draw("approachcircle", 132, 132, [ring(64, 3.2, white)])
draw("reversearrow", 128, 128, [.arrow(Double(r) / 2)])
draw("sliderb", 128, 128, [disc(r - 1, dark), disc(ball, deep), glow(ball * 0.35, ball * 0.62, red), glow(0, ball * 0.7, tone(0xFF4148, 0.6)), ring(r, r * 0.1, white)])
draw("sliderb-spec", 128, 128, [blood(ball, white, as: .shiny)])
draw("sliderfollowcircle", 308, 308, [disc(r * 2.4, tone(0xE3142E, 0.14)), ring(r * 2.4, 4, tone(0xFFFFFF, 0.6))])
draw("sliderscorepoint", 16, 16, [disc(r * 0.11, tone(0xFFFFFF, 0.85))])
draw("followpoint", 16, 16, [disc(3.6, tone(0xFFFFFF, 0.55))])
draw("lighting", 180, 180, [glow(0, 88, tone(0xFFFFFF, 0.35))])
blank("sliderendcircle", "sliderendcircleoverlay")
for n in 0...9 { draw("default-\(n)", 46, 62, [text("\(n)", 68, white)]) }

struct Burst { let name: String, seed: Float, ink: Ink, size: Float, word: String, tone: UInt32, shown: Bool }
let bursts = [
    Burst(name: "hit300", seed: 28, ink: red, size: 1, word: "300", tone: 0xFFFFFF, shown: false),
    Burst(name: "hit300k", seed: 2, ink: red, size: 1, word: "300", tone: 0xFF4148, shown: false),
    Burst(name: "hit300g", seed: 17, ink: bright, size: 1, word: "300", tone: 0xFF4148, shown: false),
    Burst(name: "hit100", seed: 32, ink: red, size: 0.85, word: "100", tone: 0x7BD88F, shown: true),
    Burst(name: "hit100k", seed: 37, ink: red, size: 0.85, word: "100", tone: 0x7BD88F, shown: true),
    Burst(name: "hit50", seed: 12, ink: deep, size: 0.75, word: "50", tone: 0xF5C04A, shown: true),
    Burst(name: "hit0", seed: 34, ink: clot, size: 0.7, word: "×", tone: 0xFF5A5F, shown: true),
]
let frames = 34
for b in bursts {
    let miss = b.name == "hit0"
    draw(b.name, 120, 60, [text(b.word, miss ? 68 : 46, tone(b.tone))])
    for k in 0..<frames - 1 {
        let part = Float(k + 1) / Float(frames), left = 1 - part, moved = miss ? 60 * part * part : -18 * (1 - left * left * left)
        let word = text(b.word, miss ? 78 : 34, tone(b.tone, min(1, left * (1 - part * part) * 1.5)), y: Double(moved))
        for scale in b.name == "hit300" ? [1, 2] : [1] { autoreleasepool { write("\(b.name)-\(k)", 380, 380, scale, [blood(ball * b.size, b.ink, part: part, seed: b.seed)] + (b.shown ? [word] : []), whole: true) } }
    }
    blank("\(b.name)-\(frames - 1)")
}

draw("cursor", 72, 72, [glow(15, 15, tone(0xFFFFFF, 0.3)), disc(15, tone(0, 0.56)), ring(15.2, 4, white)])
draw("cursormiddle", 24, 24, [blood(7, red)])
draw("cursortrail", 24, 24, [glow(3, 6, tone(0xFF4148, 0.5))])

for n in 0...9 { draw("score-\(n)", 36, 50, [text("\(n)", 48, white)]) }
for (n, s, wide, size) in [("comma", ",", 16, 48.0), ("dot", ".", 16, 48), ("percent", "%", 48, 41), ("x", "×", 32, 48)] { draw("score-\(n)", wide, 50, [text(s, size, white)]) }
draw("scorebar-bg", 470, 50, [slab(436, 22, 11, tone(0, 0.6), x: -15), slab(434, 20, 10, tone(0xFFFFFF, 0.12), x: -15)])
draw("scorebar-colour", 430, 18, [slab(430, 18, 9, deep), slab(430, 15, 7.5, red, y: -1), slab(412, 3, 1.5, tone(0xFFFFFF, 0.6), y: -4)])
for (n, ink) in [("ki", red), ("kidanger", deep), ("kidanger2", clot)] { draw("scorebar-\(n)", 56, 56, [blood(17, ink, y: 9)]) }
for (n, s, size) in [("ready", "ready?", 120.0), ("count3", "3", 190), ("count2", "2", 190), ("count1", "1", 190), ("go", "go!", 170)] { draw(n, 480, 260, [text(s, size, white)]) }

draw("spinner-bottom", 500, 500, [disc(240, tone(0, 0.55)), ring(240, 4, tone(0xFFFFFF, 0.3))])
draw("spinner-top", 500, 500, [shape(.arcs, Ink(206, 13, 0.36, 0), tone(0xFFFFFF, 0.9))])
draw("spinner-middle2", 200, 200, [blood(74, red)])
draw("spinner-middle", 500, 500, [ring(228, 5, white)])
draw("spinner-approachcircle", 384, 384, [ring(190, 5, tone(0xFFFFFF, 0.6))])
draw("spinner-rpm", 280, 56, [slab(276, 50, 12, tone(0, 0.6)), text("rpm", 24, tone(0xFFFFFF, 0.6), semibold, x: -98)])
draw("spinner-clear", 240, 70, [text("clear", 54, white)])
draw("spinner-spin", 240, 70, [text("spin", 54, white)])
blank("spinner-glow")

let lanes: [Character: Ink] = ["1": tone(0xF4EFEA), "2": red, "S": tone(0xF2B33D)]
for (n, ink) in lanes {
    let dim = ground + (ink - ground) * 0.42
    for tail in ["", "H"] { draw("mania-note\(n)\(tail)", 72, 24, [slab(69, 22, 3, ink)]) }
    draw("mania-note\(n)T", 72, 24, [slab(69, 23.8, 3, dim)])
    draw("mania-note\(n)L", 72, 8, [slab(69, 80, 0, dim)])
    blank("mania-key\(n)", "mania-key\(n)D")
}
blank("mania-stage-hint")
draw("mania-stage-light", 72, 330, [shape(.shade, Ink(0.3, 0, 0, 0), white)])
for side in ["left", "right"] { draw("mania-stage-\(side)", 6, 64, [slab(6, 80, 0, ground)]) }
for (n, s, hex) in [("300g", "perfect", UInt32(0xFFFFFF)), ("300", "great", 0xC9C3BE), ("200", "good", 0xF2B33D), ("100", "ok", 0xF2B33D), ("50", "meh", 0xE3142E), ("0", "miss", 0xE3142E)] { draw("mania-hit\(n)", 160, 44, [text(s, 28, tone(hex), semibold)]) }
for k in 0..<12 { draw("lightingN-\(k)", 260, 260, [blood(28, red, part: 0.05 + 0.8 * Float(k) / 12, seed: 22, as: .splash)], whole: true) }
draw("lightingL", 120, 120, [shape(.flare, Ink(58, 0, 0, 0), tone(0xFF2A44, 0.9))])
let waves = 120
for keys in 1...10 { for k in 0..<waves { draw("pool/\(keys)k-\(k)", 45 * keys, 73, [shape(.pool, Ink(Float(k) / Float(waves), 0, 0, 0), red, rim: tone(0x7E0A1B))]) } }

extension CGContext {
    func fill(_ path: CGPath, _ ink: Ink) { setFillColor(hue(ink)); addPath(path); fillPath() }
    func line(_ path: CGPath, _ wide: Double, _ ink: Ink, _ cap: CGLineCap = .butt) { setStrokeColor(hue(ink)); setLineWidth(wide); setLineCap(cap); addPath(path); strokePath() }
    func slab(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ ink: Ink) { fill(CGPath(rect: CGRect(x: x, y: y, width: w, height: h), transform: nil), ink) }
    func fade(_ path: CGPath, _ top: Ink, _ low: Ink, _ from: Double, _ to: Double) {
        saveGState()
        addPath(path)
        clip()
        drawLinearGradient(CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: [hue(top), hue(low)] as CFArray, locations: [0, 1])!, start: CGPoint(x: 0, y: from), end: CGPoint(x: 0, y: to), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        restoreGState()
    }
}
func hue(_ ink: Ink) -> CGColor { CGColor(srgbRed: Double(ink.x), green: Double(ink.y), blue: Double(ink.z), alpha: Double(ink.w)) }
func mixed(_ a: Ink, _ b: Ink, _ part: Float) -> Ink { a + (b - a) * part }
func round(_ x: Double, _ y: Double, _ r: Double) -> CGPath { CGPath(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2), transform: nil) }
func bend(_ x: Double, _ y: Double, _ r: Double, _ from: Double, _ turn: Double) -> CGPath { let p = CGMutablePath(); p.addRelativeArc(center: CGPoint(x: x, y: y), radius: r, startAngle: from * 2 * .pi, delta: turn * 2 * .pi); return p }
func tide(_ left: Double, _ right: Double, _ floor: Double, _ top: (Double) -> Double) -> CGPath {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: left, y: floor))
    for i in 0...Int((right - left).rounded(.up)) { let x = min(left + Double(i), right); p.addLine(to: CGPoint(x: x, y: top(x))) }
    p.addLine(to: CGPoint(x: right, y: floor))
    p.closeSubpath()
    return p
}
func tear(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGPath {
    let p = CGMutablePath(), low = y + h - w
    p.move(to: CGPoint(x: x, y: y - h))
    p.addCurve(to: CGPoint(x: x + w, y: low), control1: CGPoint(x: x + w * 0.3, y: y - h * 0.5), control2: CGPoint(x: x + w, y: low - w * 0.75))
    p.addRelativeArc(center: CGPoint(x: x, y: low), radius: w, startAngle: 0, delta: .pi)
    p.addCurve(to: CGPoint(x: x, y: y - h), control1: CGPoint(x: x - w, y: low - w * 0.75), control2: CGPoint(x: x - w * 0.3, y: y - h * 0.5))
    p.closeSubpath()
    return p
}

let bruise = tone(0x8A35C8), vein = tone(0x2B63DC), old = tone(0x7E0A1B), bone = tone(0xF4EFEA), honey = tone(0xF2B33D), lid = tone(0x17080A)
for n in ["taikohitcircle", "taikobigcircle"] {
    draw(n, 128, 128, [disc(r - 1, dark), blood(ball, white, as: .dull)], whole: true)
    draw("\(n)overlay", 128, 128, [ring(r, r * 0.1, white), blood(ball, white, as: .shiny)], whole: true)
}
let (edge, core) = (Double(r), Double(ball))
draw("taiko-roll-middle", 1, 128, [.art { c in
    for (half, ink) in [(edge, white), (edge * 0.9, dark), (core, red)] { c.slab(-1, -half, 2, half * 2, ink) }
    c.slab(-1, -33, 2, 6, tone(0xFFFFFF, 0.4))
}])
draw("taiko-roll-end", 64, 128, [.art { c in
    for (half, ink) in [(edge, white), (edge * 0.9, dark), (core, red)] { c.fill(round(-32, 0, half), ink) }
    c.line(bend(-32, 0, 30, 0.75, 0.16), 6, tone(0xFFFFFF, 0.4))
}])
draw("taiko-barline", 4, 175, [slab(2, 180, 0, tone(0xFFFFFF, 0.35))])
draw("taiko-glow", 330, 330, [glow(40, 122, tone(0xFF1A30, 0.5))], whole: true)
draw("taiko-bar-right", 1024, 200, [.art { c in
    c.slab(-512, -100, 1024, 200, tone(0x0D0D10, 0.85))
    for y in [-100.0, 98] { c.slab(-512, y, 1024, 2, tone(0xFFFFFF, 0.19)) }
}])
draw("taiko-bar-right-glow", 1024, 200, [.art { c in
    for side in [-1.0, 1] {
        c.fade(CGPath(rect: CGRect(x: -512, y: side < 0 ? -100 : 50, width: 1024, height: 50), transform: nil), tone(0xE3142E, 0.3), tone(0xE3142E, 0), side * 100, side * 50)
        c.slab(-512, side < 0 ? -100 : 98, 1024, 2, red)
    }
}])
draw("taiko-bar-left", 181, 200, [.art { c in
    c.translateBy(x: -0.5, y: 0)
    c.slab(-90, -100, 181, 200, tone(0x131317))
    c.slab(88, -100, 2, 200, tone(0xFFFFFF, 0.25))
    c.fill(round(0, 0, 73), tone(0x26262C))
    c.saveGState()
    c.addPath(round(0, 0, 47))
    c.clip()
    c.slab(-50, -50, 100, 100, tone(0x1A0A0E))
    for (late, ink) in [(true, old), (false, red)] { c.fill(tide(-50, 50, 50) { x in -8 + sin(x * 0.055 + (late ? 2 : 0)) * 3 + sin(x * 0.11 + 1) * 1.2 - (late ? 5 : 0) }, ink) }
    c.restoreGState()
    for half in [72.0, 46] { c.line(round(0, 0, half), 4, white) }
    c.slab(-2, -74, 4, 148, tone(0x131317))
}])
draw("taiko-drum-inner", 90, 200, [.art { c in
    c.fill(bend(45, 0, 44, 0.25, 0.5), tone(0xFF5A64, 0.8))
    c.slab(43, -50, 2, 100, tone(0x131317))
}])
draw("taiko-drum-outer", 90, 200, [.art { c in
    c.line(bend(-45, 0, 59, -0.25, 0.5), 22, vein)
    c.slab(-45, -74, 2, 148, tone(0x131317))
}])
let beats = [
    Burst(name: "taiko-hit300", seed: 28, ink: red, size: 0.81, word: "300", tone: 0xFFFFFF, shown: false),
    Burst(name: "taiko-hit300k", seed: 17, ink: bright, size: 1.24, word: "300", tone: 0xFF4148, shown: false),
    Burst(name: "taiko-hit100", seed: 32, ink: red, size: 0.6, word: "100", tone: 0x7BD88F, shown: true),
    Burst(name: "taiko-hit100k", seed: 37, ink: red, size: 0.9, word: "100", tone: 0x7BD88F, shown: true),
    Burst(name: "taiko-hit0", seed: 34, ink: clot, size: 0.6, word: "×", tone: 0xFF5A5F, shown: true),
]
draw("taiko-hit300g", 120, 60, [text("300", 46, tone(0xFF4148))])
for b in beats {
    let miss = b.name == "taiko-hit0", side = b.size > 0.9 ? 480 : 340
    draw(b.name, 120, 60, [text(b.word, miss ? 68 : 46, tone(b.tone))])
    for k in 0..<20 {
        let part = Float(k + 1) / Float(frames), word = text(b.word, miss ? 56 : 30, tone(b.tone), y: -72)
        for scale in b.name == "taiko-hit300" ? [1, 2] : [1] { autoreleasepool { write("\(b.name)-\(k)", side, side, scale, [blood(ball * b.size, b.ink, part: part, seed: b.seed)] + (b.shown ? [word] : []), whole: true) } }
    }
}
draw("spinner-warning", 128, 128, [disc(r - 1, dark), blood(ball, bruise), ring(r, r * 0.1, white)], whole: true)
draw("spinner-circle", 360, 360, [disc(128, dark), blood(112, bruise, as: .dull), ring(130, 9, white), shape(.arcs, Ink(152, 11, 0.36, 0), tone(0xFFFFFF, 0.9))], whole: true)
draw("spinner-osu", 240, 70, [text("clear", 54, white)])
draw("taiko-flower-group", 560, 560, [blood(74, red, part: 0.3, seed: 2)], whole: true)
for (n, tones) in [("taiko-slider", [0x3D0A14, 0x66101F, 0xA01C31]), ("taiko-slider-fail", [0x1D1D25, 0x2D2D38, 0x4A4A5A])] as [(String, [UInt32])] {
    draw(n, 776, 162, [.art { c in
        c.translateBy(x: -388, y: 81)
        let whole = CGPath(rect: CGRect(x: 0, y: -162, width: 776, height: 162), transform: nil)
        c.fade(whole, tone(tones[0], 0), tone(tones[0]), -162, 0)
        c.fill(tide(0, 776, 0) { x in let turn = x / 776 * 2 * .pi; return -81 - 15 * sin(turn * 3 + 2) - 6 * sin(turn * 4) }, tone(tones[0]))
        c.fill(tide(0, 776, 0) { x in let turn = x / 776 * 2 * .pi; return -46.5 - 12 * sin(turn * 2) - 5 * sin(turn * 5 + 1) }, tone(tones[1]))
        for (x, y, size) in [(39.0, 112.0, 5.2), (123, 26, 7.5), (213, 96, 4.5), (291, 42, 6), (388, 124, 6.8), (479, 21, 5.2), (550, 88, 6), (634, 34, 8.2), (718, 106, 4.5)] { c.fade(tear(x, -y, size, size * 1.45), mixed(tone(tones[2]), white, 0.15), tone(tones[2]), -y - size, -y + size) }
    }])
}

enum Mood { case idle, kiai, clear, fail }
func mascot(_ mood: Mood, left: Double, right: Double, sway: Double, squash: Double, hop: Double = 0) -> Layer {
    .art { c in
        let sad = mood == .fail, glad = mood == .kiai || mood == .clear, top = tone(sad ? 0x94606A : glad ? 0xFF6A78 : 0xF04658)
        c.translateBy(x: 0, y: 200)
        c.scaleBy(x: 1 / 0.6, y: 1 / 0.6)
        c.translateBy(x: 0, y: -hop - 20)
        c.rotate(by: sway)
        c.scaleBy(x: 1 + squash, y: 1 - squash)
        c.translateBy(x: 0, y: 20)
        c.fade(tear(0, -105, 60, 88), top, tone(sad ? 0x4B1E27 : glad ? 0xE3142E : 0xB50F26), -193, -17)
        let belly = CGPath(roundedRect: CGRect(x: -37, y: -59, width: 74, height: 38), cornerWidth: 11, cornerHeight: 11, transform: nil)
        c.fill(belly, bone)
        c.line(belly, 6, honey)
        for (side, lift) in [(-1.0, left), (1.0, right)] {
            let hand = CGPoint(x: side * 50, y: -70 - 12 * lift), turn = side > 0 ? 2.78 + 1.65 * lift : .pi - 2.78 - 1.65 * lift, stick = CGMutablePath()
            stick.move(to: CGPoint(x: hand.x - 4 * cos(turn), y: hand.y - 4 * sin(turn)))
            stick.addLine(to: CGPoint(x: hand.x + 46 * cos(turn), y: hand.y + 46 * sin(turn)))
            c.line(stick, 7, bone, .round)
            c.fill(round(hand.x, hand.y, 9), top)
            let eye = side * 20
            if sad {
                let cross = CGMutablePath()
                for way in [-1.0, 1] { cross.move(to: CGPoint(x: eye - 6, y: -98 - 6 * way)); cross.addLine(to: CGPoint(x: eye + 6, y: -98 + 6 * way)) }
                c.line(cross, 4, lid, .round)
            } else if glad { c.line(bend(eye, -98, 8, 0.5, 0.5), 4.5, lid, .round) } else {
                c.fill(round(eye, -98, 9), white)
                c.fill(round(eye, -96.5, 5), lid)
            }
        }
        if sad { c.line(bend(0, -75, 7, 0.5, 0.5), 4, lid, .round) } else if glad {
            c.fill(round(0, -82, 9), lid)
            c.fill(round(0, -78, 5), tone(0xFF9AA6))
        } else { c.line(bend(0, -86, 7, 0, 0.5), 4, lid, .round) }
    }
}
for k in 0..<2 {
    let way = k == 0 ? -1.0 : 1, up = Double(k)
    draw("pippidonidle\(k)", 300, 400, [mascot(.idle, left: 1 - up, right: up, sway: way * 0.03, squash: 0.02)], whole: true)
    draw("pippidonkiai\(k)", 300, 400, [mascot(.kiai, left: 1 - up, right: up, sway: way * 0.06, squash: 0.03)], whole: true)
    draw("pippidonfail\(k)", 300, 400, [mascot(.fail, left: 0, right: 0, sway: 0.05 + 0.03 * up, squash: 0.05)], whole: true)
}
for k in 0..<7 { let up = sin(Double(k) / 6 * .pi / 2); draw("pippidonclear\(k)", 300, 400, [mascot(.clear, left: 1, right: 1, sway: 0, squash: 0.08 * (1 - up) - 0.03 * up, hop: 30 * up)], whole: true) }

let shell = [ring(r * 0.91, r * 0.91 - ball + 1, dark), ring(r, r * 0.1, white), blood(ball, white, as: .shiny)]
for n in ["pear", "grapes", "apple", "orange", "bananas"] {
    draw("fruit-\(n)", 128, 128, [disc(r - 1, white), blood(ball, white, as: .dull)], whole: true)
    draw("fruit-\(n)-overlay", 128, 128, shell, whole: true)
}
draw("fruit-drop", 82, 103, [disc(26, dark), blood(27 * 0.82, white, as: .dull)], whole: true)
draw("fruit-drop-overlay", 82, 103, [ring(27, 3, white), blood(27 * 0.82, white, as: .shiny)], whole: true)
func dish(_ part: Double, _ rough: Double, _ front: Ink, _ back: Ink) -> Layer {
    .art { c in
        let (half, deep, turn) = (122.0, 93.0, part * 2 * .pi), bowl = CGMutablePath()
        c.translateBy(x: 0, y: -48)
        bowl.addRelativeArc(center: .zero, radius: 1, startAngle: 0, delta: .pi, transform: CGAffineTransform(scaleX: half, y: deep))
        c.saveGState()
        c.addPath(bowl)
        c.clip()
        c.slab(-half, 0, half * 2, deep, tone(0x070607, 0.55))
        for (late, ink) in [(true, back), (false, front)] { c.fill(tide(-half, half, deep) { x in
            let at = x / half
            return 26 - (late ? 7 : 0) + rough * (at * sin(turn + (late ? 0.5 : 0)) * 5 + sin(at * 3.4 - turn + (late ? 2 : 0)) * 3.5 + sin(at * 7 + turn * 2) * 1.5)
        }, ink) }
        c.restoreGState()
        c.line(bowl, 17, white, .round)
    }
}
let sloshes = 40
for k in 0..<sloshes {
    let part = Double(k) / Double(sloshes)
    draw("fruit-catcher-idle-\(k)", 306, 128, [dish(part, 1, red, old)], whole: true)
    draw("fruit-catcher-kiai-\(k)", 306, 128, [dish(part, 1.7, bright, red)], whole: true)
}
draw("fruit-catcher-fail", 306, 128, [dish(0, 0.4, old, clot)], whole: true)

func colour(_ ink: Ink) -> String { [ink.x, ink.y, ink.z].map { String(Int(($0 * 255).rounded())) }.joined(separator: ",") }
var ini = """
[General]
Name: Bloodbeat Blood
Author: blazee5, github.com/blazee5/bloodbeat
Version: 2.7
AnimationFramerate: 30
AllowSliderBallTint: 0
SliderBallFlip: 0
CursorCentre: 1
CursorExpand: 0
CursorRotate: 0
CursorTrailRotate: 0
HitCircleOverlayAboveNumber: 0
SpinnerFadePlayfield: 0
SpinnerNoBlink: 1

[Colours]
Combo1: 246,38,54
Combo2: \(colour(red))
Combo3: \(colour(deep))
SliderBorder: 255,255,255
SliderTrackOverride: 64,6,13
SliderBall: 255,255,255
MenuGlow: \(colour(red))
StarBreakAdditive: \(colour(red))
SongSelectActiveText: 255,255,255
SongSelectInactiveText: 200,190,186

[CatchTheBeat]
HyperDash: \(colour(honey))
HyperDashFruit: \(colour(honey))
HyperDashAfterImage: \(colour(honey))

[Fonts]
HitCirclePrefix: default
HitCircleOverlap: 2
ScorePrefix: score
ScoreOverlap: 2
ComboPrefix: score
ComboOverlap: 2

"""
for row in ["S", "12", "1S1", "1221", "12S21", "121121", "121S121", "12122121", "1212S2121", "1212SS2121"] {
    let keys = row.count
    func each(_ value: Int, _ n: Int) -> String { Array(repeating: String(value), count: n).joined(separator: ",") }
    ini += """

    [Mania]
    Keys: \(keys)
    ColumnStart: \((853 - 45 * keys) / 2)
    ColumnWidth: \(each(45, keys))
    ColumnLineWidth: \(each(0, keys + 1))
    BarlineHeight: 1
    HitPosition: 411
    LightPosition: 411
    ComboPosition: 144
    ScorePosition: 172
    JudgementLine: 0
    SpecialStyle: 0
    NoteBodyStyle: 0
    LightingNWidth: \(each(30, keys))
    LightingLWidth: \(each(30, keys))
    StageBottom: pool\\\(keys)k
    ColourBarline: 255,255,255,40

    """
    for (i, n) in row.enumerated() {
        ini += "Colour\(i + 1): \(colour(ground)),255\nColourLight\(i + 1): \(colour(lanes[n]!))\n"
        for tail in ["", "H", "L", "T"] { ini += "NoteImage\(i)\(tail): mania-note\(n)\(tail)\n" }
        for tail in ["", "D"] { ini += "KeyImage\(i)\(tail): mania-key\(n)\(tail)\n" }
    }
}
try! ini.write(toFile: "\(out)/skin.ini", atomically: true, encoding: .utf8)
