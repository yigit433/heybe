// Heybe's original app icon: a woven saddlebag with two pouches. It uses none
// of the artwork of Tendedero or ClipBoardLine.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
    bytesPerRow: size * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

func color(_ hex: Int) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}
let night = color(0x1D2B3A), madder = color(0xB23A34), deepMadder = color(0x8C2A28)
let saffron = color(0xE3A33B), wool = color(0xF6EBD6), indigo = color(0x2B5C73)

func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}
func fill(_ path: CGPath, _ fillColor: CGColor) {
    context.setFillColor(fillColor); context.addPath(path); context.fillPath()
}
func diamond(_ center: CGPoint, _ width: CGFloat, _ height: CGFloat, _ fillColor: CGColor) {
    let path = CGMutablePath()
    path.addLines(between: [CGPoint(x: center.x, y: center.y + height / 2), CGPoint(x: center.x + width / 2, y: center.y),
        CGPoint(x: center.x, y: center.y - height / 2), CGPoint(x: center.x - width / 2, y: center.y)])
    path.closeSubpath(); fill(path, fillColor)
}
func zigzag(in rect: CGRect, teeth: Int, _ fillColor: CGColor) {
    let step = rect.width / CGFloat(teeth), path = CGMutablePath()
    for tooth in 0..<teeth {
        let x = rect.minX + CGFloat(tooth) * step
        path.move(to: CGPoint(x: x, y: rect.maxY)); path.addLine(to: CGPoint(x: x + step, y: rect.maxY))
        path.addLine(to: CGPoint(x: x + step / 2, y: rect.minY)); path.closeSubpath()
    }
    fill(path, fillColor)
}

fill(rounded(CGRect(x: 50, y: 50, width: 924, height: 924), 206), night)

// The strap that goes over the shoulder.
context.setStrokeColor(saffron); context.setLineWidth(58); context.setLineCap(.butt)
context.move(to: CGPoint(x: 320, y: 590))
context.addCurve(to: CGPoint(x: 704, y: 590), control1: CGPoint(x: 320, y: 890), control2: CGPoint(x: 704, y: 890))
context.strokePath()

for x in [CGFloat(172), 532] {
    let pouch = CGRect(x: x, y: 236, width: 320, height: 390)
    // Tassels hang below the woven body.
    context.setStrokeColor(saffron); context.setLineWidth(14); context.setLineCap(.round)
    for tassel in 0..<6 {
        let tx = pouch.minX + 40 + CGFloat(tassel) * 48
        context.move(to: CGPoint(x: tx, y: 246)); context.addLine(to: CGPoint(x: tx, y: 190))
    }
    context.strokePath()
    context.saveGState()
    context.addPath(rounded(pouch, 44)); context.clip()
    fill(CGPath(rect: pouch, transform: nil), madder)
    fill(CGPath(rect: CGRect(x: x, y: 236, width: 320, height: 62), transform: nil), indigo)
    zigzag(in: CGRect(x: x, y: 262, width: 320, height: 36), teeth: 8, wool)
    fill(CGPath(rect: CGRect(x: x, y: 520, width: 320, height: 106), transform: nil), deepMadder)
    zigzag(in: CGRect(x: x, y: 484, width: 320, height: 40), teeth: 8, saffron)
    diamond(CGPoint(x: pouch.midX, y: 390), 210, 150, wool)
    diamond(CGPoint(x: pouch.midX, y: 390), 138, 98, indigo)
    diamond(CGPoint(x: pouch.midX, y: 390), 62, 44, saffron)
    context.restoreGState()
}

let output = URL(fileURLWithPath: CommandLine.arguments[1])
let destination = CGImageDestinationCreateWithURL(output as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(destination, context.makeImage()!, nil)
guard CGImageDestinationFinalize(destination) else { exit(1) }
