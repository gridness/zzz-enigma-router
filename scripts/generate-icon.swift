#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

// Generates ZZZEnigmaRouter.icns — crisp flat cartographic squircle icon (zero gradients):
// Cool-slate architectural floorplan plate with a white-cased Apple-blue route linking a
// Crimson rounded-diamond Boss, Cyan Cacophony Boss, and Amber circular Elite.
guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate-icon.swift <output.icns>\n", stderr)
    exit(1)
}

let outputPath = CommandLine.arguments[1]
let tmpRoot = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("zzz-icon-\(UUID().uuidString)")
let iconsetDir = tmpRoot.appendingPathComponent("ZZZEnigmaRouter.iconset")
try FileManager.default.createDirectory(at: iconsetDir, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: tmpRoot) }

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor {
    CGColor(srgbRed: r / 255.0, green: g / 255.0, blue: b / 255.0, alpha: a)
}

func drawRoundedDiamond(ctx: CGContext, cx: CGFloat, cy: CGFloat, side: CGFloat, corner: CGFloat, fill: CGColor, strokeWidth: CGFloat) {
    ctx.saveGState()
    ctx.translateBy(x: cx, y: cy)
    ctx.rotate(by: .pi / 4)
    let rect = CGRect(x: -side / 2, y: -side / 2, width: side, height: side)
    let path = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)
    ctx.addPath(path)
    ctx.setFillColor(fill)
    ctx.fillPath()
    ctx.addPath(path)
    ctx.setStrokeColor(rgb(255, 255, 255))
    ctx.setLineWidth(strokeWidth)
    ctx.strokePath()
    ctx.restoreGState()
}

func renderIconPNG(pixelSize: Int) throws -> Data {
    let s = CGFloat(pixelSize)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: pixelSize,
        height: pixelSize,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        throw NSError(domain: "IconGen", code: 1)
    }

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    // macOS HIG squircle inset (824 / 1024 = 0.8047)
    let inset = s * (100.0 / 1024.0)
    let body = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let radius = body.width * 0.2237
    let squircle = CGPath(roundedRect: body, cornerWidth: radius, cornerHeight: radius, transform: nil)

    // Soft drop shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.018), blur: s * 0.032, color: rgb(15, 23, 42, 0.28))
    ctx.addPath(squircle)
    ctx.setFillColor(rgb(236, 240, 245))
    ctx.fillPath()
    ctx.restoreGState()

    // Clip to squircle
    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.clip()

    // Subtle map grid lines
    ctx.setStrokeColor(rgb(15, 23, 42, 0.06))
    ctx.setLineWidth(max(1.0, s * 0.003))
    let step = body.width / 6.0
    for i in 1..<6 {
        let gx = body.minX + step * CGFloat(i)
        let gy = body.minY + step * CGFloat(i)
        ctx.move(to: CGPoint(x: gx, y: body.minY))
        ctx.addLine(to: CGPoint(x: gx, y: body.maxY))
        ctx.move(to: CGPoint(x: body.minX, y: gy))
        ctx.addLine(to: CGPoint(x: body.maxX, y: gy))
    }
    ctx.strokePath()

    // Architectural walkable floorplan silhouette (clean flat geometric rooms)
    func mapPt(_ nx: CGFloat, _ ny: CGFloat) -> CGPoint {
        CGPoint(x: body.minX + body.width * nx, y: body.minY + body.height * ny)
    }

    let floorRooms: [CGRect] = [
        CGRect(x: 0.14, y: 0.18, width: 0.26, height: 0.24),
        CGRect(x: 0.28, y: 0.34, width: 0.48, height: 0.22),
        CGRect(x: 0.56, y: 0.50, width: 0.30, height: 0.30),
        CGRect(x: 0.18, y: 0.62, width: 0.34, height: 0.22),
        CGRect(x: 0.38, y: 0.52, width: 0.22, height: 0.18),
    ]

    // White wall casing around rooms
    ctx.setFillColor(rgb(255, 255, 255))
    let wallPad = body.width * 0.026
    for r in floorRooms {
        let rr = CGRect(
            x: body.minX + body.width * r.minX - wallPad,
            y: body.minY + body.height * r.minY - wallPad,
            width: body.width * r.width + wallPad * 2,
            height: body.height * r.height + wallPad * 2
        )
        ctx.addPath(CGPath(roundedRect: rr, cornerWidth: s * 0.02, cornerHeight: s * 0.02, transform: nil))
    }
    ctx.fillPath()

    // Dark slate walkable floor
    ctx.setFillColor(rgb(64, 71, 82))
    for r in floorRooms {
        let rr = CGRect(
            x: body.minX + body.width * r.minX,
            y: body.minY + body.height * r.minY,
            width: body.width * r.width,
            height: body.height * r.height
        )
        ctx.addPath(CGPath(roundedRect: rr, cornerWidth: s * 0.012, cornerHeight: s * 0.012, transform: nil))
    }
    ctx.fillPath()

    // Crisp Apple-blue route ribbon with white casing connecting 3 targets
    let p1 = mapPt(0.28, 0.30) // Cyan Cacophony Boss
    let p2 = mapPt(0.35, 0.72) // Amber Elite
    let p3 = mapPt(0.70, 0.65) // Crimson Boss

    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    ctx.beginPath()
    ctx.move(to: p1)
    ctx.addLine(to: p2)
    ctx.addLine(to: p3)
    ctx.setStrokeColor(rgb(255, 255, 255))
    ctx.setLineWidth(max(2.5, s * 0.056))
    ctx.strokePath()

    ctx.beginPath()
    ctx.move(to: p1)
    ctx.addLine(to: p2)
    ctx.addLine(to: p3)
    ctx.setStrokeColor(rgb(0, 122, 255))
    ctx.setLineWidth(max(1.5, s * 0.028))
    ctx.strokePath()

    let collar = max(1.5, s * 0.022)

    // Pin 1: Electric Cyan rounded-diamond (Cacophony Boss)
    drawRoundedDiamond(ctx: ctx, cx: p1.x, cy: p1.y, side: s * 0.145, corner: s * 0.032, fill: rgb(0, 192, 232), strokeWidth: collar)

    // Pin 2: Amber circle (Elite)
    let eliteR = s * 0.088
    let eliteRect = CGRect(x: p2.x - eliteR, y: p2.y - eliteR, width: eliteR * 2, height: eliteR * 2)
    ctx.setFillColor(rgb(255, 141, 40))
    ctx.fillEllipse(in: eliteRect)
    ctx.setStrokeColor(rgb(255, 255, 255))
    ctx.setLineWidth(collar)
    ctx.strokeEllipse(in: eliteRect)

    // Pin 3: Prominent Crimson rounded-diamond (Primary Boss) with outer white focus halo
    let bossSide = s * 0.185
    ctx.saveGState()
    ctx.translateBy(x: p3.x, y: p3.y)
    ctx.rotate(by: .pi / 4)
    let haloSide = bossSide + s * 0.06
    let haloPath = CGPath(roundedRect: CGRect(x: -haloSide / 2, y: -haloSide / 2, width: haloSide, height: haloSide), cornerWidth: s * 0.048, cornerHeight: s * 0.048, transform: nil)
    ctx.addPath(haloPath)
    ctx.setStrokeColor(rgb(255, 56, 60, 0.45))
    ctx.setLineWidth(max(1.2, s * 0.016))
    ctx.strokePath()
    ctx.restoreGState()

    drawRoundedDiamond(ctx: ctx, cx: p3.x, cy: p3.y, side: bossSide, corner: s * 0.04, fill: rgb(255, 56, 60), strokeWidth: collar)

    // Crisp specular inner hairline rim
    ctx.addPath(squircle)
    ctx.setStrokeColor(rgb(255, 255, 255, 0.85))
    ctx.setLineWidth(max(1.0, s * 0.010))
    ctx.strokePath()

    ctx.restoreGState()

    guard let image = ctx.makeImage() else {
        throw NSError(domain: "IconGen", code: 2)
    }
    let rep = NSBitmapImageRep(cgImage: image)
    guard let data = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "IconGen", code: 3)
    }
    return data
}

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

for (name, px) in specs {
    let data = try renderIconPNG(pixelSize: px)
    try data.write(to: iconsetDir.appendingPathComponent(name))
}

let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", iconsetDir.path, "-o", outputPath]
try proc.run()
proc.waitUntilExit()
if proc.terminationStatus != 0 {
    fputs("iconutil failed with status \(proc.terminationStatus)\n", stderr)
    exit(proc.terminationStatus)
}
