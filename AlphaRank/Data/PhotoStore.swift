import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

enum PhotoStoreError: Error { case invalidKey, invalidImage }
actor PhotoStore {
    private let directory: URL
    init(root: URL = URL.applicationSupportDirectory.appendingPathComponent("AlphaRank", isDirectory: true)) {
        directory = root.appendingPathComponent("Photos", isDirectory: true)
    }
    private func path(for key: String) throws -> URL {
        guard let uuid = UUID(uuidString: key), uuid.uuidString == key else { throw PhotoStoreError.invalidKey }
        return directory.appendingPathComponent(key + ".jpg")
    }
    func put(_ bytes: Data) throws -> String {
        let image = try Self.resizePhoto(bytes)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var folder = directory
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        let key = UUID().uuidString
        try image.write(to: path(for: key), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        return key
    }
    func get(_ key: String) throws -> Data? {
        let file = try path(for: key)
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        return try Data(contentsOf: file)
    }
    func remove(_ key: String) throws {
        let file = try path(for: key)
        if FileManager.default.fileExists(atPath: file.path) { try FileManager.default.removeItem(at: file) }
    }
    func list() throws -> [String] {
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "jpg" && UUID(uuidString: $0.deletingPathExtension().lastPathComponent) != nil }
            .map { $0.deletingPathExtension().lastPathComponent }.sorted()
    }
    static func isValidBackupPhoto(_ bytes: Data) -> Bool {
        guard bytes.count <= 2 * 1024 * 1024, let source = CGImageSourceCreateWithData(bytes as CFData, nil),
              CGImageSourceGetType(source) == UTType.jpeg.identifier as CFString,
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return false }
        return image.width == 512 && image.height == 512
    }
    func restorePhoto(_ bytes: Data, preferredKey: String) throws -> (key: String, created: Bool) {
        guard Self.isValidBackupPhoto(bytes) else { throw PhotoStoreError.invalidImage }
        if let existing = try get(preferredKey) {
            if existing == bytes { return (preferredKey, false) }
        }
        let key = try get(preferredKey) == nil ? preferredKey : UUID().uuidString
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var folder = directory
        var values = URLResourceValues(); values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        try bytes.write(to: path(for: key), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        return (key, true)
    }
    static func resizePhoto(_ bytes: Data) throws -> Data {
        guard let source = CGImageSourceCreateWithData(bytes as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              let thumb = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 1024
              ] as CFDictionary),
              let context = CGContext(data: nil, width: 512, height: 512, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { throw PhotoStoreError.invalidImage }
        let scale = max(512 / CGFloat(thumb.width), 512 / CGFloat(thumb.height))
        let width = CGFloat(thumb.width) * scale, height = CGFloat(thumb.height) * scale
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 512, height: 512))
        context.interpolationQuality = .high
        context.draw(thumb, in: CGRect(x: (512 - width) / 2, y: (512 - height) / 2, width: width, height: height))
        let output = NSMutableData()
        guard let image = context.makeImage(),
              let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil)
        else { throw PhotoStoreError.invalidImage }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.8] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw PhotoStoreError.invalidImage }
        return output as Data
    }
}
