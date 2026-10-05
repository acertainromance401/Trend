import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import CryptoKit

guard CommandLine.arguments.count == 2 else {
    fatalError("Usage: swift scripts/finalize-store-screenshots.swift <generated-poster-directory>")
}
let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!

func bitmap(width: Int, height: Int) -> CGContext {
    let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                            bytesPerRow: 0, space: colorSpace,
                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.setFillColor(CGColor(gray: 1, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    context.interpolationQuality = .high
    return context
}

func rgbPNG(_ image: CGImage) -> Data {
    let context = bitmap(width: image.width, height: image.height)
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    let data = NSMutableData()
    let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, context.makeImage()!, nil)
    guard CGImageDestinationFinalize(destination) else { fatalError("PNG encoding failed") }
    let result = data as Data
    guard result.count > 25, result[25] == 2 else { fatalError("Expected RGB PNG without alpha") }
    return result
}

var manifest: [[String: Any]] = []
let sheet = bitmap(width: 1440, height: 1557)
for (row, locale) in ["ko", "en", "ja"].enumerated() {
    for index in 1...6 {
        let relativePath = "\(locale)/WAVY-\(locale)-\(index).png"
        let file = root.appendingPathComponent(relativePath)
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              image.width == 1284, image.height == 2778 else {
            fatalError("Missing or invalid 1284x2778 poster: \(relativePath)")
        }
        let data = rgbPNG(image)
        // Only the 18 named, generated posters are replaced; source captures are preserved.
        try data.write(to: file, options: .atomic)
        manifest.append([
            "path": relativePath, "locale": locale, "width": image.width, "height": image.height,
            "alpha": false, "sha256": SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        ])
        sheet.draw(image, in: CGRect(x: (index - 1) * 240, y: (2 - row) * 519, width: 240, height: 519))
        print("Validated \(relativePath): 1284x2778 RGB, no alpha")
    }
}
let contents: [String: Any] = [
    "app": "WAVY", "version": "1.0.0", "build": "12", "date": "2026-09-09",
    "device": "iPhone 14 Plus / iOS 26.1 Simulator", "displaySlot": "6.5-inch",
    "data": "Illustrative DEBUG preview data, disclosed on every poster; not live usage figures",
    "screenshots": manifest
]
try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
    .write(to: root.appendingPathComponent("manifest.json"), options: .atomic)
try rgbPNG(sheet.makeImage()!).write(to: root.appendingPathComponent("contact-sheet.png"), options: .atomic)