// Run from ios/ with: swift Tools/RenderBrand.swift
import AppKit

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}

func render(_ name: String, width: Int, height: Int, scale: Int, alpha: Bool, draw: () -> Void) throws {
    let bitmap = CGContext(data: nil, width: width * scale, height: height * scale, bitsPerComponent: 8,
                           bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                           bitmapInfo: (alpha ? CGImageAlphaInfo.premultipliedLast : .noneSkipLast).rawValue)!
    let context = NSGraphicsContext(cgContext: bitmap, flipped: true)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context.cgContext, flipped: true)
    context.cgContext.translateBy(x: 0, y: CGFloat(height * scale))
    context.cgContext.scaleBy(x: CGFloat(scale), y: -CGFloat(scale))
    draw()
    NSGraphicsContext.restoreGraphicsState()
    let url = URL(fileURLWithPath: "SOPA/Baukasten.xcassets/" + name + ".png")
    let image = NSBitmapImageRep(cgImage: bitmap.makeImage()!)
    try image.representation(using: .png, properties: [:])!.write(to: url)
}

func brick(_ x: CGFloat, _ y: CGFloat, _ angle: CGFloat, _ side: CGFloat,
           _ face: Int, _ edge: Int, letter: String? = nil, pipe: Int = 0) {
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.translateBy(x: x, y: y)
    ctx.rotate(by: angle)
    ctx.scaleBy(x: side / 100, y: side / 100)
    for (dy, tint) in [(9,edge),(0,face)] {
        color(tint).setFill()
        NSBezierPath(roundedRect: NSRect(x: -50,y: -50 + dy,width: 100,height: 100), xRadius: 22,yRadius: 22).fill()
    }
    if let letter {
        let font = NSFont.systemFont(ofSize: 78, weight: .black)
        let rounded = NSFont(descriptor: font.fontDescriptor.withDesign(.rounded)!, size: 78)!
        let string = NSAttributedString(string: letter, attributes: [.font: rounded, .foregroundColor: color(0x3b2540)])
        string.draw(at: CGPoint(x: -string.size().width / 2, y: -string.size().height / 2))
    } else {
        let path = NSBezierPath()
        path.move(to: NSPoint(x: 0, y: -50))
        path.curve(to: NSPoint(x: 50, y: 0), controlPoint1: NSPoint(x: 0, y: -16), controlPoint2: NSPoint(x: 14, y: 0))
        for (width, tint) in [(32,edge),(25,pipe)] {
            color(tint).setStroke()
            path.lineWidth = CGFloat(width)
            path.stroke()
        }
    }
}

func dot(_ x: CGFloat,_ y: CGFloat,_ r: CGFloat,_ tint: Int) {
    color(tint).setFill()
    NSBezierPath(ovalIn: NSRect(x: x-r, y: y-r, width: r*2,height: r*2)).fill()
}

try render("Blocks.imageset/Blocks", width: 500, height: 372, scale: 3, alpha: true) {
    brick(-12, 86, 0.2, 88, 0xfffaef, 0xe1b688, pipe: 0xff7543)
    brick(502, 69, -1.34, 86, 0xfffaf0, 0xe1b688, pipe: 0x9879df)
    brick(113, 303, -2, 88, 0xfff9e9, 0xd9ac82, pipe: 0x24ad91)
    brick(390, 293, 2.1, 81, 0xfff9ed, 0xd9ac82, pipe: 0xff7b48)
    dot(126, 54, 14, 0x21b095)
    dot(356, 23, 10, 0xff8955)
    dot(265, 290, 13, 0xffb624)
    dot(30, 259, 8, 0xb898f2)
    brick(86, 157, -0.15, 105, 0xff794d, 0xd25531, letter: "S")
    brick(195, 140, 0.055, 107, 0xffce4d, 0xe19b31, letter: "O")
    brick(307, 160, -0.06, 107, 0x56d8bd, 0x2aa88d, letter: "P")
    brick(417, 142, 0.12, 105, 0xc9b3ff, 0x9b7acf, letter: "A")
}

try render("Baukasten.appiconset/Icon", width: 1024, height: 1024, scale: 1, alpha: false) {
    color(0xfff0d6).setFill()
    NSRect(x: 0, y: 0, width: 1024, height: 1024).fill()
    brick(314, 297, -0.1, 366, 0xff794d, 0xd25531, letter: "S")
    brick(718, 287, 0.09, 366, 0xffce4d, 0xe19b31, letter: "O")
    brick(306, 702, 0.06, 366, 0x56d8bd, 0x2aa88d, letter: "P")
    brick(712, 700, -0.085, 366, 0xc9b3ff, 0x9b7acf, letter: "A")
}
