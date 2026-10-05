import AppKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct ManifestTest: Decodable { let attachments: [Attachment] }
struct Attachment: Decodable {
    let exportedFileName: String
    let suggestedHumanReadableName: String
}

let arguments = CommandLine.arguments
guard arguments.count == 3 else {
    fatalError("Usage: swift scripts/prepare-store-screenshots.swift <xcresult-attachments> <output-directory>")
}
let source = URL(fileURLWithPath: arguments[1], isDirectory: true)
let output = URL(fileURLWithPath: arguments[2], isDirectory: true)
let tests = try JSONDecoder().decode([ManifestTest].self, from: Data(contentsOf: source.appendingPathComponent("manifest.json")))
let files = FileManager.default
var exported = Set<String>()
for attachment in tests.flatMap(\.attachments) {
    let name = attachment.suggestedHumanReadableName
    guard name.hasPrefix("store-"), attachment.exportedFileName.hasSuffix(".png") else { continue }
    let stem = String(name.split(separator: "_")[0])
    let parts = stem.split(separator: "-")
    guard parts.count >= 4 else { continue }
    let locale = String(parts[1])
    guard ["ko", "en", "ja"].contains(locale), let index = Int(parts[2]), (1...6).contains(index) else { continue }
    let directory = output.appendingPathComponent("raw/\(locale)", isDirectory: true)
    try files.createDirectory(at: directory, withIntermediateDirectories: true)
    let input = source.appendingPathComponent(attachment.exportedFileName)
    let destination = directory.appendingPathComponent(stem + ".png")
    guard !files.fileExists(atPath: destination.path) else { fatalError("Refusing to overwrite \(destination.path)") }
    let imageSource = CGImageSourceCreateWithURL(input as CFURL, nil)!
    let image = CGImageSourceCreateImageAtIndex(imageSource, 0, nil)!
    guard (image.width == 1284 && image.height == 2778) || (image.width == 1320 && image.height == 2868) else {
        fatalError("Unexpected screenshot size \(image.width)x\(image.height)")
    }
    // App Store Connect는 알파 채널이 없는 이미지만 허용한다.
    let context = CGContext(data: nil, width: image.width, height: image.height,
                            bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.setFillColor(NSColor.white.cgColor)
    context.fill(CGRect(x: 0, y: 0, width: image.width, height: image.height))
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    let writer = CGImageDestinationCreateWithURL(destination as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(writer, context.makeImage()!, nil)
    guard CGImageDestinationFinalize(writer) else { fatalError("PNG export failed") }
    exported.insert(stem)
    print("\(locale): \(stem).png — \(image.width) × \(image.height), RGB/no alpha")
}
guard exported.count == 18 else { fatalError("Expected 18 screenshots; found \(exported.count)") }