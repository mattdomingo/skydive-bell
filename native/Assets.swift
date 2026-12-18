import AppKit

// Use the page's original vector art for both the window and the app icon.
let page = try String(contentsOfFile: "web/index.html", encoding: .utf8)
guard let tag = page.range(of: #"<svg class="art" "#),
      let end = page[tag.upperBound...].range(of: "</svg>") else {
    fatalError("Missing bell illustration in web/index.html")
}
let svg = #"<svg xmlns="http://www.w3.org/2000/svg" width="780" height="600" "# +
    page[tag.upperBound..<end.upperBound]
guard let bell = NSImage(data: Data(svg.utf8)) else { fatalError("Cannot render bell SVG") }

func draw(_ filename: String, width: Int, height: Int, icon: Bool) throws {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ) else { fatalError("Cannot allocate bitmap") }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let w = CGFloat(width)
    if icon {
        NSColor(srgbRed: 0.99, green: 0.94, blue: 0.80, alpha: 1).setFill()
        let bounds = NSRect(x: w * 0.07, y: w * 0.07, width: w * 0.86, height: w * 0.86)
        NSBezierPath(roundedRect: bounds, xRadius: w * 0.2, yRadius: w * 0.2).fill()
        bell.draw(in: NSRect(x: w * 0.08, y: w * 0.18, width: w * 0.84, height: w * 0.65))
    } else {
        bell.draw(in: NSRect(x: 0, y: 0, width: width, height: height))
    }
    NSGraphicsContext.restoreGraphicsState()
    guard let png = bitmap.representation(using: .png, properties: [:]) else {
        fatalError("Cannot encode PNG")
    }
    try png.write(to: URL(fileURLWithPath: "build/" + filename))
}

try draw("Bell.png", width: 520, height: 400, icon: false)
for side in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let suffix = scale == 1 ? "" : "@2x"
        let name = "AppIcon.iconset/icon_\(side)x\(side)\(suffix).png"
        try draw(name, width: side * scale, height: side * scale, icon: true)
    }
}

// Render the same two strikes as the web page to a 16-bit mono WAV.
let partials: [(Double, Double, Double)] = [
    (1, 0.32, 2.1), (2.01, 0.13, 1.15), (2.72, 0.068, 0.69), (4.13, 0.039, 0.36)
]
func strike(_ t: Double, _ pitch: Double) -> Double {
    guard t > 0 else { return 0 }
    var value = 0.0
    for (ratio, amplitude, duration) in partials where t < duration {
        let attack = min(1, t / 0.006)
        let decay = pow(0.0001 / amplitude, max(0, t - 0.006) / (duration - 0.006))
        value += sin(2 * .pi * pitch * ratio * t) * amplitude * attack * decay
    }
    return value
}

let rate = 44100
let count = Int(2.64 * Double(rate))
var data = Data()
func append<T: FixedWidthInteger>(_ number: T) {
    withUnsafeBytes(of: number.littleEndian) { data.append(contentsOf: $0) }
}
data.append(contentsOf: "RIFF".utf8)
append(UInt32(36 + count * 2))
data.append(contentsOf: "WAVEfmt ".utf8)
append(UInt32(16))
append(UInt16(1)) // linear PCM
append(UInt16(1)) // mono
append(UInt32(rate))
append(UInt32(rate * 2))
append(UInt16(2))
append(UInt16(16))
data.append(contentsOf: "data".utf8)
append(UInt32(count * 2))
for frame in 0..<count {
    let t = Double(frame) / Double(rate)
    let value = strike(t, 880) + strike(t - 0.53, 659.26)
    append(Int16((32767 * value).rounded()))
}
try data.write(to: URL(fileURLWithPath: "build/chime.wav"))
