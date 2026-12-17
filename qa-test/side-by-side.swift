import AppKit

let arguments = CommandLine.arguments
guard arguments.count == 4 else {
    FileHandle.standardError.write("usage: swift side-by-side.swift <design.png> <staging.png> <out.jpg>\n".data(using: .utf8)!)
    exit(1)
}

let panelHeight: CGFloat = 1200
let labelHeight: CGFloat = 56
let gap: CGFloat = 16

func loadBitmap(_ path: String) -> NSBitmapImageRep {
    guard let data = FileManager.default.contents(atPath: path), let bitmap = NSBitmapImageRep(data: data) else {
        FileHandle.standardError.write("cannot read image: \(path)\n".data(using: .utf8)!)
        exit(1)
    }
    return bitmap
}

let panels = [("Design", loadBitmap(arguments[1])), ("Staging", loadBitmap(arguments[2]))]
let widths = panels.map { CGFloat($0.1.pixelsWide) * panelHeight / CGFloat($0.1.pixelsHigh) }
let canvasWidth = Int(widths.reduce(0, +) + gap * CGFloat(panels.count - 1))
let canvasHeight = Int(panelHeight + labelHeight)

guard let canvas = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: canvasWidth, pixelsHigh: canvasHeight, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0), let context = NSGraphicsContext(bitmapImageRep: canvas) else {
    FileHandle.standardError.write("cannot create canvas\n".data(using: .utf8)!)
    exit(1)
}
NSGraphicsContext.current = context
context.imageInterpolation = .high
NSColor(white: 0.53, alpha: 1).setFill()
NSRect(x: 0, y: 0, width: canvasWidth, height: canvasHeight).fill()

let labelAttributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 30), .foregroundColor: NSColor.black]
var x: CGFloat = 0
for (index, (label, bitmap)) in panels.enumerated() {
    NSColor.white.setFill()
    NSRect(x: x, y: panelHeight, width: widths[index], height: labelHeight).fill()
    (label as NSString).draw(at: NSPoint(x: x + 14, y: panelHeight + 12), withAttributes: labelAttributes)
    bitmap.draw(in: NSRect(x: x, y: 0, width: widths[index], height: panelHeight))
    x += widths[index] + gap
}
NSGraphicsContext.current = nil

guard let jpeg = canvas.representation(using: .jpeg, properties: [.compressionFactor: 0.75]) else {
    FileHandle.standardError.write("cannot encode jpeg\n".data(using: .utf8)!)
    exit(1)
}
FileManager.default.createFile(atPath: arguments[3], contents: jpeg)
